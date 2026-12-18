import sys
import json
import math
import argparse
from pathlib import Path
from typing import Dict, Any, List, Tuple
import numpy as np
import pandas as pd

import csv_column_selector as csel
import blind_2stage_router as b2r

U64 = 2.0 ** -53

def run_blind_csv_audit(
    audit_dir: Path,
    csv_override: str = "",
    cols_override: str = "",
    coupled_override: str = "",
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    state_path = audit_dir / "config" / "auditor_state.json"
    sel_path   = audit_dir / "config" / "selected_columns.json"

    state = json.loads(state_path.read_text(encoding="utf-8"))
    awk_cmd = state.get("awk_command", ["awk"])
    schema_awk    = audit_dir / "awk" / "csv_schema_inspector.awk"
    extractor_awk = audit_dir / "awk" / "csv_column_extractor.awk"
    oracle_awk    = audit_dir / "awk" / "exact_28d_rational_oracle.awk"

    out_dir = audit_dir / "output"
    out_dir.mkdir(parents=True, exist_ok=True)

    if csv_override or cols_override or coupled_override or (not sel_path.exists()):
        prev_meta = json.loads(sel_path.read_text(encoding="utf-8")) if sel_path.exists() else {}
        target_csv = Path(csv_override) if csv_override else Path(prev_meta.get("active_csv_path", state["active_csv_path"]))
        demo_csv_default = audit_dir / "input" / "demo_blind_sequences.csv"
        is_demo = (target_csv.exists() and demo_csv_default.exists() and
                   target_csv.resolve() == demo_csv_default.resolve())
        schema_df = csel.profile_csv_with_posix_awk(
            target_csv, awk_cmd, schema_awk, out_dir / "00_csv_schema_profile.csv"
        )
        id_col_idx = csel.detect_default_id_column(schema_df)
        c_spec = cols_override if cols_override else prev_meta.get("selection_spec", "ALL_NUMERIC")
        g_spec = coupled_override if coupled_override else prev_meta.get("coupled_group_config", {}).get("mode", "AUTO")
        sel_cols = csel.parse_column_selection(c_spec, schema_df, require_auditable=True)
        grp_cfg  = csel.parse_coupled_groups(g_spec, sel_cols, schema_df)
        tsv_path = out_dir / "00b_selected_raw_tokens.tsv"
        df_tokens = csel.extract_selected_columns_with_posix_awk(
            target_csv, sel_cols, id_col_idx, awk_cmd, extractor_awk, tsv_path
        )
        sel_meta = {
            "active_csv_path": str(target_csv),
            "is_demo_csv": is_demo,
            "sealed_truth_csv_path": state.get("sealed_truth_csv_path", "") if is_demo else "",
            "id_col_idx": id_col_idx,
            "selection_spec": c_spec,
            "selected_columns": [{"col_idx": idx, "col_name": nm} for idx, nm in sel_cols],
            "coupled_group_config": grp_cfg,
            "selected_raw_tokens_tsv": str(tsv_path),
            "n_selected_columns": len(sel_cols),
            "n_extracted_rows": len(df_tokens),
        }
        sel_path.write_text(json.dumps(sel_meta, indent=2, ensure_ascii=False), encoding="utf-8")
    else:
        sel_meta = json.loads(sel_path.read_text(encoding="utf-8"))
        df_tokens = pd.read_csv(sel_meta["selected_raw_tokens_tsv"], sep="\t", dtype=str, keep_default_na=False)

    selected_columns = sel_meta["selected_columns"]
    coupled_cfg      = sel_meta["coupled_group_config"]
    n_rows           = len(df_tokens)

    # 1. Stage 1 + Stage 2A: 各選択列の縦方向ブラインド判別 & 推論
    col_results: Dict[str, Dict[str, Any]] = {}
    for c_info in selected_columns:
        c_name = c_info["col_name"]
        raw_list = df_tokens[c_name].tolist()
        col_results[c_name] = b2r.audit_single_column_vertical(c_name, raw_list, n_rows)
        col_results[c_name]["col_idx"] = int(c_info["col_idx"])
        col_results[c_name]["coupled_group"] = "-"

    # 2. Stage 2B: 複数列選択時の横方向・共通分母ベクトル LLL 連成復元
    if len(selected_columns) >= 2 and coupled_cfg.get("mode", "AUTO") != "NONE":
        b2r.discover_and_solve_horizontal_coupled_columns(col_results, coupled_cfg, n_rows)

    # 3. 純粋 POSIX awk 基数 10^7 オラクルによる一括28桁認証
    awk_requests: List[Tuple[str, str, int, int, int, int]] = []
    for c_info in selected_columns:
        c_name = c_info["col_name"]
        res = col_results[c_name]
        for r_i, (mode, pv, qv, nd, dfv) in res["records"].items():
            awk_requests.append((mode, f"R|{c_name}|{r_i}", pv, qv, nd, dfv))
        for r_i, (pn, qn) in res["naive_pq"].items():
            awk_requests.append(("RAT", f"N|{c_name}|{r_i}", pn, qn, 0, 0))

    certified_map = b2r.certify_batch_via_posix_awk(awk_cmd, oracle_awk, awk_requests)

    # デモCSVモードの場合は封印真値テーブルと照合 (ユーザー独自の任意CSVでは自動スキップ)
    truth_lookup: Dict[Tuple[int, str], Dict[str, Any]] = {}
    has_truth = False
    truth_csv_str = sel_meta.get("sealed_truth_csv_path", "")
    if sel_meta.get("is_demo_csv", False) and truth_csv_str and Path(truth_csv_str).exists():
        df_tr = pd.read_csv(truth_csv_str, dtype=str)
        for _, tr_row in df_tr.iterrows():
            truth_lookup[(int(tr_row["row_idx"]), str(tr_row["col_name"]))] = {
                "recoverable_mode": int(tr_row["recoverable_mode"]),
                "true_P": str(tr_row["true_P"]),
                "true_Q": str(tr_row["true_Q"]),
                "true_28d": str(tr_row["true_28d"]),
            }
        has_truth = True

    # 4. 監査出力CSV 4種 (列サマリー / 行×列詳細ログ / 28桁再構成ワイドCSV / gnuplot用数値CSV) の構築
    row_audit_records = []
    wide_dict: Dict[str, List[str]] = {
        "row_idx": df_tokens["row_idx"].tolist(),
        "row_label": df_tokens["row_label"].tolist(),
    }
    summary_records = []

    for order_k, c_info in enumerate(selected_columns, start=1):
        c_idx  = int(c_info["col_idx"])
        c_name = str(c_info["col_name"])
        res    = col_results[c_name]
        parsed = res["parsed"]
        recs   = res["records"]

        wide_col_vals, q_log10_list, ulp_diff_list = [], [], []
        n_valid     = int(res["n_valid"])
        n_recovered = 0
        n_abstained = 0
        gt_router_ok, gt_naive_ok, gt_halluc, gt_eval_cnt = 0, 0, 0, 0

        for r_i in range(n_rows):
            row_num_1based = int(df_tokens.iloc[r_i]["row_idx"])
            row_label_str  = str(df_tokens.iloc[r_i]["row_label"])
            raw_tok        = str(df_tokens.iloc[r_i][c_name])
            is_val, _, _, f_val, sig_d = parsed[r_i]

            naive_key = f"N|{c_name}|{r_i}"
            _, _, naive_28d = certified_map.get(naive_key, ("0", "1", "NA"))

            if not is_val:
                cell_status = "MISSING_OR_NONNUMERIC"
                cert_p_s, cert_q_s, cert_28d = "", "", "NA"
                log10_q, ulp_diff = float("nan"), float("nan")
                wide_col_vals.append("NA")
            elif r_i in recs:
                n_recovered += 1
                cell_status = "CERTIFIED_28D"
                r_key = f"R|{c_name}|{r_i}"
                cert_p_s, cert_q_s, cert_28d = certified_map[r_key]
                log10_q = round(math.log10(max(1.0, float(int(cert_q_s)))), 4)
                q_log10_list.append(log10_q)
                rec_f64 = float(cert_28d)
                ulp_diff = round(abs(rec_f64 - f_val) / (max(abs(f_val), 1e-300) * U64), 4)
                ulp_diff_list.append(ulp_diff)
                wide_col_vals.append(cert_28d)
            else:
                n_abstained += 1
                cell_status = "SAFE_ABSTAIN"
                cert_p_s, cert_q_s, cert_28d = "", "", "SAFE_ABSTAIN"
                log10_q, ulp_diff = float("nan"), float("nan")
                wide_col_vals.append(f"SAFE_ABSTAIN({raw_tok})")

            row_rec = {
                "row_idx": row_num_1based,
                "row_label": row_label_str,
                "col_idx": c_idx,
                "col_name": c_name,
                "raw_input_token": raw_tok,
                "input_sig_digits": sig_d,
                "cell_status": cell_status,
                "detected_pattern": res["detected_pattern"],
                "solver_route": res["solver_route"],
                "coupled_group": res["coupled_group"],
                "certified_P": cert_p_s,
                "certified_Q": cert_q_s,
                "log10_certified_Q": log10_q,
                "certified_28d_value": cert_28d,
                "deviation_from_input_ulps": ulp_diff,
                "naive_cf_28d_value": naive_28d,
            }

            if has_truth and is_val and (row_num_1based, c_name) in truth_lookup:
                gt_info = truth_lookup[(row_num_1based, c_name)]
                gt_eval_cnt += 1
                t28   = gt_info["true_28d"]
                rmode = gt_info["recoverable_mode"]
                row_rec["sealed_truth_28d"] = t28

                if rmode == 0:
                    is_r_ok = (cell_status == "SAFE_ABSTAIN")
                    if cell_status == "CERTIFIED_28D":
                        gt_halluc += 1
                    is_n_ok = False
                elif rmode == 2 and res["solver_route"] != "GATE_3H_HORIZONTAL_MULTICOL_LLL":
                    is_r_ok = (cell_status == "SAFE_ABSTAIN")
                    if cell_status == "CERTIFIED_28D" and cert_28d != t28:
                        gt_halluc += 1
                    is_n_ok = (naive_28d == t28)
                else:
                    is_r_ok = (cert_28d == t28)
                    if cell_status == "CERTIFIED_28D" and cert_28d != t28:
                        gt_halluc += 1
                    is_n_ok = (naive_28d == t28)

                if is_r_ok:
                    gt_router_ok += 1
                if is_n_ok:
                    gt_naive_ok += 1
                row_rec["audit_decision_correct"] = int(is_r_ok)
                row_rec["naive_cf_correct"] = int(is_n_ok)

            row_audit_records.append(row_rec)

        wide_dict[c_name] = wide_col_vals
        cov_pct  = 100.0 * n_recovered / float(max(1, n_valid))
        abst_pct = 100.0 * n_abstained / float(max(1, n_valid))

        sum_rec = {
            "plot_order": order_k,
            "col_idx": c_idx,
            "col_name": c_name,
            "valid_rows": n_valid,
            "certified_28d_rows": n_recovered,
            "safe_abstain_rows": n_abstained,
            "certified_coverage_pct": round(cov_pct, 4),
            "safe_abstain_pct": round(abst_pct, 4),
            "coverage_mcse_pct": round(b2r.mcse_pct(cov_pct, n_valid), 4),
            "detected_pattern": res["detected_pattern"],
            "solver_route": res["solver_route"],
            "coupled_group": res["coupled_group"],
            "diag_metric_name": res["diag_metric_name"],
            "diag_metric_val": round(float(res["diag_metric_val"]), 6),
            "median_log10_Q": round(float(np.median(q_log10_list)), 4) if q_log10_list else 0.0,
            "max_log10_Q": round(float(np.max(q_log10_list)), 4) if q_log10_list else 0.0,
            "median_input_ulp_shift": round(float(np.median(ulp_diff_list)), 3) if ulp_diff_list else 0.0,
        }
        if has_truth and gt_eval_cnt > 0:
            r_acc = 100.0 * gt_router_ok / float(gt_eval_cnt)
            n_acc = 100.0 * gt_naive_ok / float(gt_eval_cnt)
            h_pct = 100.0 * gt_halluc / float(gt_eval_cnt)
            sum_rec["truth_naive_cf_acc_pct"]  = round(n_acc, 4)
            sum_rec["truth_router_acc_pct"]    = round(r_acc, 4)
            sum_rec["truth_router_mcse_pct"]   = round(b2r.mcse_pct(r_acc, gt_eval_cnt), 4)
            sum_rec["truth_hallucination_pct"] = round(h_pct, 4)

        summary_records.append(sum_rec)

    df_summary = pd.DataFrame(summary_records)
    df_rows    = pd.DataFrame(row_audit_records)
    df_wide    = pd.DataFrame(wide_dict)

    df_summary.to_csv(out_dir / "01_column_audit_summary.csv", index=False)
    df_rows.to_csv(out_dir / "02_row_level_28digit_audit.csv", index=False)
    df_wide.to_csv(out_dir / "03_reconstructed_28digit_wide.csv", index=False)

    gp_rows = []
    for _, sr in df_summary.iterrows():
        gp_rows.append({
            "plot_order": int(sr["plot_order"]),
            "col_idx": int(sr["col_idx"]),
            "short_label": str(sr["col_name"])[:18].replace("_", "-"),
            "certified_pct": float(sr["certified_coverage_pct"]),
            "abstain_pct": float(sr["safe_abstain_pct"]),
            "mcse_pct": float(sr["coverage_mcse_pct"]),
            "median_log10_Q": float(sr["median_log10_Q"]),
            "median_ulp_shift": max(float(sr["median_input_ulp_shift"]), 1e-3),
            "naive_acc_pct": float(sr["truth_naive_cf_acc_pct"]) if "truth_naive_cf_acc_pct" in df_summary.columns else 0.0,
            "router_acc_pct": float(sr["truth_router_acc_pct"]) if "truth_router_acc_pct" in df_summary.columns else float(sr["certified_coverage_pct"]),
        })
    pd.DataFrame(gp_rows).to_csv(out_dir / "04_gnuplot_column_metrics.csv", index=False)

    return df_summary, df_rows, df_wide

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description="2-Stage Blind CSV 28-Digit Inference & Falsification Auditor")
    ap.add_argument("--audit-dir", default="blind_csv_28d_auditor")
    ap.add_argument("--csv", default="", help="Path to target CSV file")
    ap.add_argument("--cols", default="", help="Column selection spec, e.g. 'ALL_NUMERIC', '2', '2,4,6-9'")
    ap.add_argument("--coupled", default="", help="Horizontal coupled LLL mode: AUTO, SELECTED, NONE, or '6-9'")
    args = ap.parse_args()
    df_s, _, _ = run_blind_csv_audit(Path(args.audit_dir), args.csv, args.cols, args.coupled)
    print(df_s.to_string(index=False))
