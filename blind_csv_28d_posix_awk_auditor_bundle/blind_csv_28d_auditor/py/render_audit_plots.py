import os
import json
import math
import shutil
import subprocess
from pathlib import Path
import numpy as np
import pandas as pd

def render_all_audit_plots(audit_dir: Path) -> list:
    out_dir  = audit_dir / "output"
    gp_dir   = audit_dir / "gp"
    plot_dir = audit_dir / "plots"
    gp_dir.mkdir(parents=True, exist_ok=True)
    plot_dir.mkdir(parents=True, exist_ok=True)

    sum_csv = out_dir / "01_column_audit_summary.csv"
    row_csv = out_dir / "02_row_level_28digit_audit.csv"
    sch_csv = out_dir / "00_csv_schema_profile.csv"
    if not (sum_csv.exists() and row_csv.exists()):
        raise RuntimeError("01_column_audit_summary.csv が未生成です。先に Part 4 を実行してください。")

    df_sum = pd.read_csv(sum_csv)
    df_row = pd.read_csv(row_csv)
    df_sch = pd.read_csv(sch_csv) if sch_csv.exists() else pd.DataFrame()

    sch_digits_map = {}
    if not df_sch.empty and "col_idx" in df_sch.columns and "avg_str_digits" in df_sch.columns:
        sch_digits_map = dict(zip(df_sch["col_idx"].astype(int), df_sch["avg_str_digits"].astype(float)))

    has_truth = ("truth_router_acc_pct" in df_sum.columns)
    n_cols = len(df_sum)

    # 1. gnuplot 用列メトリクスCSVの拡張保存 (04_gnuplot_column_metrics.csv)
    max_ulp_by_col = {}
    for c_name, grp in df_row.groupby("col_name"):
        valid_u = pd.to_numeric(grp["deviation_from_input_ulps"], errors="coerce").dropna()
        max_ulp_by_col[str(c_name)] = float(valid_u.max()) if len(valid_u) > 0 else 0.001

    gp_col_rows = []
    for _, sr in df_sum.iterrows():
        c_idx = int(sr["col_idx"])
        c_nm  = str(sr["col_name"])
        clean_lbl = f"C{c_idx}:{c_nm[:14]}".replace(",", "_").replace('"', "").replace("'", "")
        med_lq  = float(sr["median_log10_Q"])
        max_lq  = float(sr["max_log10_Q"])
        med_ulp = max(float(sr["median_input_ulp_shift"]), 0.001)
        max_ulp = max(max_ulp_by_col.get(c_nm, med_ulp), med_ulp, 0.001)
        in_dig  = float(sch_digits_map.get(c_idx, 16.0))
        req_dig = (2.0 + 2.0 * med_lq) if float(sr["certified_coverage_pct"]) > 0 else 0.0

        gp_col_rows.append({
            "plot_order": int(sr["plot_order"]),
            "col_idx": c_idx,
            "short_label": clean_lbl,
            "certified_pct": float(sr["certified_coverage_pct"]),
            "abstain_pct": float(sr["safe_abstain_pct"]),
            "mcse_pct": float(sr["coverage_mcse_pct"]),
            "median_log10_Q": med_lq,
            "median_ulp_shift": med_ulp,
            "naive_acc_pct": float(sr["truth_naive_cf_acc_pct"]) if has_truth else 0.0,
            "router_acc_pct": float(sr["truth_router_acc_pct"]) if has_truth else float(sr["certified_coverage_pct"]),
            "max_log10_Q": max_lq,
            "max_ulp_shift": max_ulp,
            "halluc_pct": float(sr["truth_hallucination_pct"]) if has_truth else 0.0,
            "input_str_digits": in_dig,
            "implied_req_scalar_digits": round(req_dig, 3),
        })

    df_gp_col = pd.DataFrame(gp_col_rows)
    gp_col_csv = out_dir / "04_gnuplot_column_metrics.csv"
    df_gp_col.to_csv(gp_col_csv, index=False)

    # 2. 行×列レベルの 28桁認証セル vs 安全棄却セル座標CSV (05a / 05b)
    order_map = dict(zip(df_sum["col_name"].astype(str), df_sum["plot_order"].astype(int)))
    cert_pts, abst_pts = [], []
    for _, rr in df_row.iterrows():
        r_idx = int(rr["row_idx"])
        p_ord = int(order_map.get(str(rr["col_name"]), 1))
        x_jit = r_idx + (p_ord - 0.5 * (n_cols + 1)) * (0.35 / max(1, n_cols))
        st = str(rr["cell_status"])
        if st == "CERTIFIED_28D":
            lq = float(rr["log10_certified_Q"]) if pd.notna(rr["log10_certified_Q"]) else 0.0
            cert_pts.append({"x_row": round(x_jit, 4), "row_idx": r_idx, "plot_order": p_ord, "log10_Q": lq})
        elif st == "SAFE_ABSTAIN":
            abst_pts.append({"x_row": round(x_jit, 4), "row_idx": r_idx, "plot_order": p_ord, "y_abst": -0.75})

    csv_05a = out_dir / "05a_gnuplot_certified_cells.csv"
    csv_05b = out_dir / "05b_gnuplot_abstained_cells.csv"
    pd.DataFrame(cert_pts, columns=["x_row", "row_idx", "plot_order", "log10_Q"]).to_csv(csv_05a, index=False)
    pd.DataFrame(abst_pts, columns=["x_row", "row_idx", "plot_order", "y_abst"]).to_csv(csv_05b, index=False)

    # 3. ゲート別セル配分集計CSV (06_gnuplot_gate_counts.csv)
    gate_defs = [
        ("GATE_0_DIRECT_EXACT_RAT",           "G0:DirectExact"),
        ("GATE_1A_S1_TUBE_EARLY_STOP_CF",     "G1A:BinomSparse"),
        ("GATE_1B_S1_TUBE_EARLY_STOP_CF",     "G1B:BinomSym"),
        ("GATE_2_CROSS_ROW_LCM_TUBE_CF",      "G2:FineGridLCM"),
        ("GATE_3V_FRACTION_FREE_INTEGER_LLL", "G3V:VertLLL"),
        ("GATE_3H_HORIZONTAL_MULTICOL_LLL",   "G3H:HorizLLL"),
        ("GATE_4_QUOTIENT_CF_LOG_SIEVE",      "G4:TFIDFSieve"),
        ("GATE_5_SAFE_ABSTAIN",               "G5:SafeAbstain"),
    ]
    gate_rows = []
    for g_idx, (g_key, g_short) in enumerate(gate_defs, start=1):
        sub_g = df_row[df_row["solver_route"] == g_key]
        c_cert = int((sub_g["cell_status"] == "CERTIFIED_28D").sum())
        c_abst = int((sub_g["cell_status"] == "SAFE_ABSTAIN").sum())
        gate_rows.append({
            "gate_num": g_idx,
            "gate_id": g_key,
            "gate_label": g_short,
            "certified_cells": c_cert,
            "abstained_cells": c_abst,
            "total_cells": c_cert + c_abst,
        })
    df_gate = pd.DataFrame(gate_rows)
    csv_06 = out_dir / "06_gnuplot_gate_counts.csv"
    df_gate.to_csv(csv_06, index=False)

    x_max_col   = float(n_cols) + 0.65
    max_lq_y    = max(15.0, float(df_gp_col["max_log10_Q"].max()) * 1.18)
    max_ulp_y   = max(100.0, float(df_gp_col["max_ulp_shift"].max()) * 4.0)
    n_data_rows = max(1, int(df_row["row_idx"].max()))
    max_gate_y  = max(5.0, float(df_gate["total_cells"].max()) * 1.22)
    max_dig_y   = max(22.0, float(df_gp_col["implied_req_scalar_digits"].max()) * 1.18)

    COMMON_GP = """set datafile separator ","
set grid back lc rgb "#D8DEE9" lw 0.9 dt 3
set border lw 1.2 lc rgb "#2E3440"
"""

    gp1_tpl = COMMON_GP + f"""__TERM_LINE__
set output "__OUT_FILE__"
set multiplot layout 1,2 title "2-Stage Blind CSV 28-Digit Auditor: Coverage and Irreducible Denominator Horizon" font ",13"

set xrange [0.35:{x_max_col:.2f}]
set xtics noenhanced rotate by -22 font ",9"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.28

set title "(A) Certified 28-Digit Coverage vs Safe Abstention (%)"
set ylabel "Cell Share (%)"
set yrange [0:116]
set key top right box opaque font ",8"
plot "{gp_col_csv}" every ::1 using ($1-0.15):4:xtic(3) with boxes lc rgb "#27AE60" title "Certified 28-Digit Truth (%)", \\
     "" every ::1 using ($1+0.15):5 with boxes lc rgb "#E67E22" title "Gate-5 Safe Abstention (%)"

set title "(B) Recovered Denominator Scale log10(Q) vs float64 Scalar Limit"
set ylabel "Irreducible Denominator Scale log10(Q)"
set yrange [0:{max_lq_y:.2f}]
set arrow 1 from 0.35,7.827 to {x_max_col:.2f},7.827 nohead lc rgb "#C0392B" lw 1.8 dt 2
set arrow 2 from 0.35,13.350 to {x_max_col:.2f},13.350 nohead lc rgb "#2980B9" lw 1.8 dt 3
set key top right box opaque font ",8"
plot "{gp_col_csv}" every ::1 using ($1-0.15):7:xtic(3) with boxes lc rgb "#2980B9" title "Median log10(Certified Q)", \\
     "" every ::1 using ($1+0.15):11 with boxes lc rgb "#16A085" title "Max log10(Certified Q)", \\
     1/0 with lines lc rgb "#C0392B" lw 1.8 dt 2 title "Scalar float64 Limit (2^{{26}}: 7.83)", \\
     1/0 with lines lc rgb "#2980B9" lw 1.8 dt 3 title "Scalar 28d CF Horizon (13.35)"
unset arrow 1
unset arrow 2

unset multiplot
"""

    row_plot_clauses = []
    if len(cert_pts) > 0:
        row_plot_clauses.append(f'"{csv_05a}" every ::1 using 1:4 with points pt 7 ps 0.85 lc rgb "#27AE60" title "CERTIFIED 28d Cell (log10 Q)"')
    if len(abst_pts) > 0:
        row_plot_clauses.append(f'"{csv_05b}" every ::1 using 1:4 with points pt 2 ps 1.05 lw 1.6 lc rgb "#C0392B" title "SAFE ABSTAIN Cell (y = -0.75)"')
    if not row_plot_clauses:
        row_plot_clauses.append('0 with lines lc rgb "#CCCCCC" notitle')
    row_plot_cmd = "plot " + ", \\\n     ".join(row_plot_clauses)

    gp2_tpl = COMMON_GP + f"""__TERM_LINE__
set output "__OUT_FILE__"
set multiplot layout 1,2 title "Forward Noise Removal (in float64 ULPs) and Row-Level Certification Map" font ",13"

set xrange [0.35:{x_max_col:.2f}]
set xtics noenhanced rotate by -22 font ",9"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.28

set title "(A) Forward Noise Removed by 28d Recovery (float64 ULP Units)"
set ylabel "Deviation |Certified 28d - Input| (float64 ULPs, Log)"
set logscale y 10
set yrange [0.0005:{max_ulp_y:.2f}]
set arrow 3 from 0.35,0.5 to {x_max_col:.2f},0.5 nohead lc rgb "#7F8C8D" lw 1.6 dt 2
set key top right box opaque font ",8"
plot "{gp_col_csv}" every ::1 using ($1-0.15):8:xtic(3) with boxes lc rgb "#8E44AD" title "Median ULP Correction", \\
     "" every ::1 using ($1+0.15):12 with boxes lc rgb "#D35400" title "Max ULP Correction", \\
     1/0 with lines lc rgb "#7F8C8D" lw 1.6 dt 2 title "Clean 0.5-ULP Rounding Floor"
unset arrow 3
unset logscale y

set xtics autofreq rotate by 0 font ",9"
set xrange [0.2:{n_data_rows + 0.8:.2f}]
set yrange [-1.6:{max_lq_y:.2f}]
set title "(B) Row-by-Row Cell Certification and Denominator Map"
set xlabel "CSV Data Row Index"
set ylabel "log10(Certified Q)  [Safe Abstain plotted at -0.75]"
set arrow 4 from 0.2,0.0 to {n_data_rows + 0.8:.2f},0.0 nohead lc rgb "#555555" lw 1.1 dt 3
set key top right box opaque font ",8"
{row_plot_cmd}
unset arrow 4

unset multiplot
"""

    if has_truth:
        panel3b_block = f"""set xrange [0.35:{x_max_col:.2f}]
set xtics noenhanced rotate by -22 font ",9"
set yrange [0:116]
set boxwidth 0.22
set title "(B) Blind Router vs Unclassified Naive CF Decision Accuracy (%)"
set ylabel "Verified Accuracy / Hallucination Rate (%)"
set key top right box opaque font ",8"
plot "{gp_col_csv}" every ::1 using ($1-0.23):9:xtic(3) with boxes lc rgb "#95A5A6" title "Unclassified Naive CF Acc (%)", \\
     "" every ::1 using ($1+0.00):10 with boxes lc rgb "#27AE60" title "2-Stage Blind Router Acc (%)", \\
     "" every ::1 using ($1+0.23):13 with boxes lc rgb "#C0392B" title "False 28d Hallucination (%)"
"""
    else:
        panel3b_block = f"""set xrange [0.35:{x_max_col:.2f}]
set xtics noenhanced rotate by -22 font ",9"
set yrange [0:{max_dig_y:.2f}]
set boxwidth 0.28
set title "(B) Input String Digits vs Required Scalar Legendre Digits"
set ylabel "Significant Decimal Digits"
set arrow 5 from 0.35,15.955 to {x_max_col:.2f},15.955 nohead lc rgb "#C0392B" lw 1.8 dt 2
set key top right box opaque font ",8"
plot "{gp_col_csv}" every ::1 using ($1-0.15):14:xtic(3) with boxes lc rgb "#2980B9" title "Observed Input String Digits", \\
     "" every ::1 using ($1+0.15):15 with boxes lc rgb "#16A085" title "Implied Scalar Digits (2+2 log10 Q)", \\
     1/0 with lines lc rgb "#C0392B" lw 1.8 dt 2 title "IEEE 754 float64 (15.955 digits)"
unset arrow 5
"""

    gp3_tpl = COMMON_GP + f"""__TERM_LINE__
set output "__OUT_FILE__"
set multiplot layout 1,2 title "2-Stage Router Gate Allocation and Precision Verification" font ",13"

set xrange [0.35:8.65]
set yrange [0:{max_gate_y:.2f}]
set xtics noenhanced rotate by -22 font ",9"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.52
set title "(A) Cell Allocation Across Stage-1 / Stage-2 Gates"
set ylabel "Audited Cell Count"
set key top right box opaque font ",8"
plot "{csv_06}" every ::1 using 1:4:xtic(3) with boxes lc rgb "#2980B9" title "Certified 28-Digit Cells", \\
     "" every ::1 using 1:5 with boxes lc rgb "#E67E22" title "Safe-Abstained Cells"

{panel3b_block}

unset multiplot
"""

    specs = [
        ("audit_fig01_coverage_and_denominator_horizon", 1640, 740, 13.4, 6.0, gp1_tpl),
        ("audit_fig02_ulp_contamination_and_row_map",    1640, 740, 13.4, 6.0, gp2_tpl),
        ("audit_fig03_router_gate_and_verification",     1640, 740, 13.4, 6.0, gp3_tpl),
    ]

    has_gnuplot = (shutil.which("gnuplot") is not None)
    avail_terms = set()
    if has_gnuplot:
        tp = subprocess.run(["gnuplot", "-e", "print GPVAL_TERMINALS"], text=True, capture_output=True, check=True)
        avail_terms = set(tp.stdout.split())

    def png_term(w: int, h: int) -> str:
        if "pngcairo" in avail_terms:
            return f'set terminal pngcairo size {w},{h} enhanced font "Sans,11" linewidth 1.5'
        return f'set terminal png size {w},{h}'

    def vec_term(wi: float, hi: float):
        if "pdfcairo" in avail_terms:
            return (f'set terminal pdfcairo size {wi:.1f}in,{hi:.1f}in enhanced font "Sans,10" linewidth 1.4', "pdf")
        return (f'set terminal svg size {int(wi*120)},{int(hi*120)} enhanced font "Sans,11"', "svg")

    rendered = []
    for stem, pw, ph, vw, vh, tpl in specs:
        png_out = plot_dir / f"{stem}.png"
        gp_png  = gp_dir / f"{stem}_png.gp"
        gp_png.write_text(tpl.replace("__TERM_LINE__", png_term(pw, ph)).replace("__OUT_FILE__", str(png_out)), encoding="utf-8")

        v_t, v_ext = vec_term(vw, vh)
        vec_out = plot_dir / f"{stem}.{v_ext}"
        gp_vec  = gp_dir / f"{stem}_{v_ext}.gp"
        gp_vec.write_text(tpl.replace("__TERM_LINE__", v_t).replace("__OUT_FILE__", str(vec_out)), encoding="utf-8")

        if has_gnuplot:
            subprocess.run(["gnuplot", str(gp_png)], check=True)
            subprocess.run(["gnuplot", str(gp_vec)], check=True)
            rendered.extend([png_out, vec_out])

    if not has_gnuplot:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt

        fig, axes = plt.subplots(1, 2, figsize=(13.2, 5.2))
        xp = np.arange(len(df_gp_col))
        axes[0].bar(xp - 0.16, df_gp_col["certified_pct"], width=0.32, color="#27AE60", label="Certified 28d (%)")
        axes[0].bar(xp + 0.16, df_gp_col["abstain_pct"],   width=0.32, color="#E67E22", label="Safe Abstain (%)")
        axes[0].set_xticks(xp); axes[0].set_xticklabels(df_gp_col["short_label"], rotation=22, ha="right", fontsize=8)
        axes[0].set_ylim(0, 115); axes[0].set_title("(A) Certified 28d Coverage vs Safe Abstention (%)"); axes[0].legend()
        axes[1].bar(xp - 0.16, df_gp_col["median_log10_Q"], width=0.32, color="#2980B9", label="Median log10(Q)")
        axes[1].bar(xp + 0.16, df_gp_col["max_log10_Q"],    width=0.32, color="#16A085", label="Max log10(Q)")
        axes[1].axhline(7.827, color="#C0392B", linestyle="--", label="Scalar float64 Limit (7.83)")
        axes[1].axhline(13.350, color="#2980B9", linestyle=":", label="Scalar 28d CF Limit (13.35)")
        axes[1].set_xticks(xp); axes[1].set_xticklabels(df_gp_col["short_label"], rotation=22, ha="right", fontsize=8)
        axes[1].set_title("(B) Recovered Denominator Scale log10(Q)"); axes[1].legend()
        plt.tight_layout()
        p1_png = plot_dir / "audit_fig01_coverage_and_denominator_horizon.png"
        p1_pdf = plot_dir / "audit_fig01_coverage_and_denominator_horizon.pdf"
        fig.savefig(p1_png, dpi=160); fig.savefig(p1_pdf); plt.close(fig)
        rendered.extend([p1_png, p1_pdf])

    return rendered

if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--audit-dir", default="blind_csv_28d_auditor")
    args = ap.parse_args()
    files = render_all_audit_plots(Path(args.audit_dir))
    print("Rendered plot files:", [str(f) for f in files])
