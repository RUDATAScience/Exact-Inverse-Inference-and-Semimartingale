import subprocess
from pathlib import Path
from typing import List, Tuple, Dict, Any
import pandas as pd

def profile_csv_with_posix_awk(csv_path: Path, awk_cmd: List[str], schema_awk_path: Path, out_schema_csv: Path) -> pd.DataFrame:
    proc = subprocess.run(
        awk_cmd + ["-f", str(schema_awk_path), str(csv_path)],
        text=True, capture_output=True, check=True
    )
    out_schema_csv.write_text(proc.stdout, encoding="utf-8")
    return pd.read_csv(out_schema_csv)

def detect_default_id_column(schema_df: pd.DataFrame) -> int:
    non_aud = schema_df[schema_df["is_auditable"] == 0]
    if len(non_aud) > 0:
        return int(non_aud.iloc[0]["col_idx"])
    return 0

def _resolve_single_token(tok: str, idx_to_name: Dict[int, str], name_to_idx: Dict[str, int]) -> List[int]:
    tok = tok.strip()
    if not tok:
        return []
    for sep in [":", "-"]:
        if sep in tok and tok not in name_to_idx:
            parts = tok.split(sep, 1)
            left, right = parts[0].strip(), parts[1].strip()
            l_idx = int(left) if left.isdigit() else name_to_idx.get(left, None)
            r_idx = int(right) if right.isdigit() else name_to_idx.get(right, None)
            if l_idx is not None and r_idx is not None:
                step = 1 if l_idx <= r_idx else -1
                return [i for i in range(l_idx, r_idx + step, step) if i in idx_to_name]
    if tok.isdigit():
        c_i = int(tok)
        if c_i not in idx_to_name:
            raise ValueError(f"列番号 {c_i} は範囲外です (有効範囲: 1..{max(idx_to_name.keys())})。")
        return [c_i]
    if tok in name_to_idx:
        return [name_to_idx[tok]]
    lower_map = {k.lower(): v for k, v in name_to_idx.items()}
    if tok.lower() in lower_map:
        return [lower_map[tok.lower()]]
    raise ValueError(f"指定された列 '{tok}' が見つかりません。利用可能な列: {list(name_to_idx.keys())}")

def parse_column_selection(selection_spec: str, schema_df: pd.DataFrame, require_auditable: bool = True) -> List[Tuple[int, str]]:
    idx_to_name = {int(r["col_idx"]): str(r["col_name"]) for _, r in schema_df.iterrows()}
    name_to_idx = {str(r["col_name"]): int(r["col_idx"]) for _, r in schema_df.iterrows()}
    aud_set     = {int(r["col_idx"]) for _, r in schema_df.iterrows() if int(r["is_auditable"]) == 1}

    spec = (selection_spec or "").strip()
    if spec.upper() in ("", "ALL", "ALL_NUMERIC", "AUTO", "*"):
        chosen = [int(r["col_idx"]) for _, r in schema_df.iterrows() if int(r["is_auditable"]) == 1]
    else:
        chosen = []
        for raw_tok in spec.split(","):
            for c_i in _resolve_single_token(raw_tok, idx_to_name, name_to_idx):
                if c_i not in chosen:
                    chosen.append(c_i)
        if require_auditable:
            non_num = [idx_to_name[i] for i in chosen if i not in aud_set]
            if non_num:
                raise ValueError(f"選択列 {non_num} は数値行が4行未満のため監査対象外です。")

    if not chosen:
        raise ValueError("監査可能な数値列が1つも選択されていません。")
    return [(i, idx_to_name[i]) for i in chosen]

def parse_coupled_groups(group_spec: str, selected_cols: List[Tuple[int, str]], schema_df: pd.DataFrame) -> Dict[str, Any]:
    spec = (group_spec or "AUTO").strip()
    u_spec = spec.upper()
    sel_indices = [c[0] for c in selected_cols]
    idx_to_name = {int(r["col_idx"]): str(r["col_name"]) for _, r in schema_df.iterrows()}
    name_to_idx = {str(r["col_name"]): int(r["col_idx"]) for _, r in schema_df.iterrows()}

    if u_spec in ("NONE", "OFF", "FALSE", "SINGLE_ONLY"):
        return {"mode": "NONE", "explicit_groups": []}
    if u_spec in ("AUTO", ""):
        return {"mode": "AUTO", "explicit_groups": []}
    if u_spec in ("SELECTED", "ALL_SELECTED"):
        grp = [c[1] for c in selected_cols] if len(selected_cols) >= 2 else []
        return {"mode": "EXPLICIT", "explicit_groups": [grp] if grp else []}

    groups = []
    for g_str in spec.split(";"):
        g_str = g_str.strip()
        if not g_str:
            continue
        g_idx = []
        for tok in g_str.split(","):
            for c_i in _resolve_single_token(tok, idx_to_name, name_to_idx):
                if c_i in sel_indices and c_i not in g_idx:
                    g_idx.append(c_i)
        if len(g_idx) >= 2:
            groups.append([idx_to_name[i] for i in g_idx])
    return {"mode": "EXPLICIT", "explicit_groups": groups}

def extract_selected_columns_with_posix_awk(
    csv_path: Path,
    selected_cols: List[Tuple[int, str]],
    id_col_idx: int,
    awk_cmd: List[str],
    extractor_awk_path: Path,
    out_tsv_path: Path,
) -> pd.DataFrame:
    cols_arg = ",".join(str(c[0]) for c in selected_cols)
    proc = subprocess.run(
        awk_cmd + [
            "-v", f"COLS={cols_arg}",
            "-v", f"ID_COL={id_col_idx}",
            "-f", str(extractor_awk_path),
            str(csv_path),
        ],
        text=True, capture_output=True, check=True
    )
    out_tsv_path.write_text(proc.stdout, encoding="utf-8")
    return pd.read_csv(out_tsv_path, sep="\t", dtype=str, keep_default_na=False)
