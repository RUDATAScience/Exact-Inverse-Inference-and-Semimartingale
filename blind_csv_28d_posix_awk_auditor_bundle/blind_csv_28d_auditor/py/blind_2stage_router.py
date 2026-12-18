import math
import subprocess
from pathlib import Path
from decimal import Decimal, InvalidOperation, ROUND_HALF_EVEN, localcontext
from typing import List, Tuple, Dict, Any
import numpy as np

U64 = 2.0 ** -53

def mcse_pct(pct_val: float, n_items: int) -> float:
    if n_items <= 0:
        return 0.0
    p = min(max(pct_val / 100.0, 0.0), 1.0)
    return 100.0 * math.sqrt(p * (1.0 - p) / float(n_items))

def exact_token_to_rational(tok_str: str) -> Tuple[bool, int, int, float, int]:
    # 生のCSV文字列トークンを劣化なしで厳密整数比 (num, den) に変換する
    # - 16..18桁の標準 IEEE 754 float64 出力文字列は exact binary64 比率 (分母 2^s) に変換
    # - 15桁以下の丸め10進小数および 19桁以上の多倍長10進小数は厳密 10進比率 m / 10^k に変換
    s = (tok_str or "").strip()
    if not s or s.lower() in ("na", "nan", "null", "none", "inf", "-inf", "+inf"):
        return False, 0, 1, float("nan"), 0
    try:
        d = Decimal(s)
    except InvalidOperation:
        return False, 0, 1, float("nan"), 0
    if not d.is_finite():
        return False, 0, 1, float("nan"), 0

    sign, digits, exp = d.as_tuple()
    nz = list(digits)
    while len(nz) > 1 and nz[0] == 0:
        nz.pop(0)
    sig_d = len(nz)
    f_val = float(d)

    if d == 0:
        return True, 0, 1, 0.0, 1
    if exp >= 0:
        return True, int(d), 1, f_val, sig_d

    if 16 <= sig_d <= 18 and 1e-300 < abs(f_val) < 1e300:
        nb, db = f_val.as_integer_ratio()
        return True, nb, db, f_val, sig_d

    m_int = int("".join(str(x) for x in digits))
    if sign:
        m_int = -m_int
    den_10 = 10 ** (-exp)
    g = math.gcd(abs(m_int), den_10)
    return True, m_int // g, den_10 // g, f_val, sig_d

def cf_naive_bounded(num: int, den: int, q_max: int = 50_000_000) -> Tuple[int, int]:
    # 未分類の単純打ち切り連分数 (比較ベースライン用)
    if num == 0:
        return 0, 1
    sgn = -1 if (num < 0) ^ (den < 0) else 1
    a, b = abs(num), abs(den)
    p2, p1, q2, q1 = 0, 1, 1, 0
    while b != 0:
        quo, rem = divmod(a, b)
        pc, qc = quo * p1 + p2, quo * q1 + q2
        if qc > q_max:
            break
        p2, p1, q2, q1 = p1, pc, q1, qc
        a, b = b, rem
    return sgn * p1, max(1, q1)

def cf_khinchin_jump_probe(num: int, den: int, q_search_max: int = 100_000, jump_thresh: int = 600) -> Tuple[bool, int, int, int]:
    # Gate 1 (二項・粗〜中格子検知): 真の既約分母直後での部分商異常跳躍を純整数互除法で検出
    if num == 0:
        return True, 0, 1, 10**9
    sgn = -1 if (num < 0) ^ (den < 0) else 1
    a, b = abs(num), abs(den)
    p2, p1, q2, q1 = 0, 1, 1, 0
    best_jump = 0
    best_pq = (0, 1)
    step = 0
    while b != 0:
        quo, rem = divmod(a, b)
        pc, qc = quo * p1 + p2, quo * q1 + q2
        if rem == 0 and qc <= q_search_max:
            return True, sgn * pc, qc, 10**9
        if step >= 1 and q1 <= q_search_max:
            if quo > best_jump:
                best_jump = int(min(quo, 10**9))
                best_pq = (sgn * p1, q1)
            if quo >= jump_thresh and q1 >= 1:
                return True, sgn * p1, q1, int(min(quo, 10**9))
        if qc > q_search_max * max(jump_thresh, 2000):
            break
        p2, p1, q2, q1 = p1, pc, q1, qc
        a, b = b, rem
        step += 1
    return False, best_pq[0], best_pq[1], best_jump

def cross_row_lcm_tube_block(nums: List[int], dens: List[int], fvals: List[float],
                             q_grid_max: int = 1_000_000, lcm_cap: int = 2_500_000) -> Tuple[bool, List[int], List[int], int]:
    # Gate 2 (正規・細密標本格子 S1信頼管 + 行間LCM整合ゲート)
    scale_ref = max(1.0, float(np.median(np.abs(fvals)))) if fvals else 1.0
    for eta_base in (2.0e-12, 4.0e-11):
        eta_probe = eta_base * scale_ref
        min_p, min_q = [], []
        possible = True
        lcm_q = 1
        for ni, di, fv in zip(nums, dens, fvals):
            if ni == 0:
                min_p.append(0); min_q.append(1)
                continue
            sgn = -1 if (ni < 0) ^ (di < 0) else 1
            a, b = abs(ni), abs(di)
            p2, p1, q2, q1 = 0, 1, 1, 0
            found_term = None
            while b != 0:
                quo, rem = divmod(a, b)
                pc, qc = quo * p1 + p2, quo * q1 + q2
                if qc > q_grid_max:
                    break
                if qc >= 1 and abs(fv - (sgn * pc) / float(qc)) <= eta_probe:
                    found_term = (sgn * pc, qc)
                    break
                p2, p1, q2, q1 = p1, pc, q1, qc
                a, b = b, rem
            if found_term is None:
                possible = False
                break
            min_p.append(found_term[0])
            min_q.append(found_term[1])
            lcm_q = (lcm_q * found_term[1]) // math.gcd(lcm_q, found_term[1])
            if lcm_q > lcm_cap:
                possible = False
                break
        if possible and len(min_p) == len(nums):
            return True, min_p, min_q, int(lcm_q)
    return False, [], [], lcm_cap + 1

def fraction_free_lll_simultaneous(num_list: List[int], den_list: List[int],
                                   q_max_est: int = 2 * 10**14) -> Tuple[float, int, List[int]]:
    # Gate 3 / S2 (de Weger / Cohen 型・無分数整数 Gram-Schmidt LLL 同時ディオファントス近似)
    K = len(num_list)
    if K < 2:
        p1, q1 = cf_naive_bounded(num_list[0], den_list[0], min(q_max_est, 50_000_000))
        return 1.0, q1, [p1]

    lcm_den = 1
    for dv in den_list:
        lcm_den = (lcm_den * dv) // math.gcd(lcm_den, dv)
    W = lcm_den * max(1, (2 * q_max_est) // lcm_den + 1)
    scaled_nums = [ni * (W // di) for ni, di in zip(num_list, den_list)]
    C0 = max(1, W // (2 * max(den_list)))
    n_dim = K + 1

    B = [[C0] + scaled_nums] + [[0] * (i + 1) + [-W] + [0] * (K - 1 - i) for i in range(K)]
    d = [1] * (n_dim + 1)
    lam = [[0] * n_dim for _ in range(n_dim)]

    for i in range(n_dim):
        for j in range(i + 1):
            u = sum(B[i][c] * B[j][c] for c in range(n_dim))
            for l in range(j):
                u = (d[l + 1] * u - lam[i][l] * lam[j][l]) // d[l]
            if j < i:
                lam[i][j] = u
            else:
                d[i + 1] = u

    def red_step(ki: int, li: int):
        if 2 * abs(lam[ki][li]) > d[li + 1]:
            nr, dr = lam[ki][li], d[li + 1]
            qr = (2 * nr + dr) // (2 * dr) if nr >= 0 else -((2 * (-nr) + dr) // (2 * dr))
            if qr != 0:
                B[ki] = [B[ki][c] - qr * B[li][c] for c in range(n_dim)]
                lam[ki][li] -= qr * d[li + 1]
                for m_i in range(li):
                    lam[ki][m_i] -= qr * lam[li][m_i]

    def swap_step(ki: int):
        B[ki], B[ki - 1] = B[ki - 1], B[ki]
        for j_i in range(ki - 1):
            lam[ki][j_i], lam[ki - 1][j_i] = lam[ki - 1][j_i], lam[ki][j_i]
        lk = lam[ki][ki - 1]
        Bv = (d[ki - 1] * d[ki + 1] + lk * lk) // d[ki]
        for i_i in range(ki + 1, n_dim):
            tv = lam[i_i][ki]
            lam[i_i][ki] = (d[ki + 1] * lam[i_i][ki - 1] - lk * tv) // d[ki]
            lam[i_i][ki - 1] = (Bv * tv + lk * lam[i_i][ki]) // d[ki + 1]
        d[ki] = Bv

    k = 1
    while k < n_dim:
        red_step(k, k - 1)
        if 4 * (d[k + 1] * d[k - 1] + lam[k][k - 1] ** 2) < 3 * (d[k] ** 2):
            swap_step(k)
            k = max(1, k - 1)
        else:
            for l in range(k - 2, -1, -1):
                red_step(k, l)
            k += 1

    log10_det_root = (math.log10(float(C0)) + K * math.log10(float(W))) / (K + 1.0)
    log10_gauss = 0.5 * math.log10((K + 1.0) / (2.0 * math.pi * math.e)) + log10_det_root

    best_q = 1
    best_rho = 1e9
    for row in B:
        if row[0] == 0:
            continue
        qc = abs(row[0]) // C0
        if 1 <= qc <= q_max_est:
            l10_r = 0.5 * math.log10(max(1, sum(int(x) * int(x) for x in row)))
            rho_r = 10.0 ** (l10_r - log10_gauss)
            if rho_r < best_rho:
                best_rho = rho_r
                best_q = qc

    p_cands = [
        (best_q * ni + di // 2) // di if ni >= 0 else -((best_q * (-ni) + di // 2) // di)
        for ni, di in zip(num_list, den_list)
    ]
    return float(best_rho), int(best_q), p_cands

def build_log_basis_cache(n_doc_candidates: List[int]) -> Dict[Tuple[int, int], Tuple[float, Decimal]]:
    cache: Dict[Tuple[int, int], Tuple[float, Decimal]] = {}
    seen_ratios = set()
    with localcontext() as c50:
        c50.prec = 50; c50.rounding = ROUND_HALF_EVEN
        for nd in n_doc_candidates:
            if nd < 2 or nd > 256:
                continue
            for df_v in range(1, nd):
                g = math.gcd(nd, df_v)
                key_red = (nd // g, df_v // g)
                if key_red in seen_ratios:
                    continue
                seen_ratios.add(key_red)
                dec_ln = (Decimal(key_red[0]) / Decimal(key_red[1])).ln()
                cache[(nd, df_v)] = (float(dec_ln), dec_ln)
    return cache

def tfidf_log_sieve_element(val_f64: float, log_cache: Dict[Tuple[int, int], Tuple[float, Decimal]],
                            q_tf_max: int = 20_000) -> Tuple[bool, int, int, int, int, float]:
    # Gate 4 / S3-A (超越TF-IDF 対数基底・商連分数ふるい)
    if val_f64 == 0.0:
        return True, 0, 1, 48, 24, 0.0
    sgn = -1 if val_f64 < 0 else 1
    abs_v = abs(val_f64)
    best_rel = 1e9
    best_tup = (0, 1, 48, 1)

    for (nd, df_c), (ln_f, ln_dec) in log_cache.items():
        quot = abs_v / ln_f
        if quot <= 0.0 or quot > 1e6:
            continue
        num, den = quot.as_integer_ratio()
        a, b = num, den
        p2, p1, q2, q1 = 0, 1, 1, 0
        while b != 0:
            quo, rem = divmod(a, b)
            pc, qc = quo * p1 + p2, quo * q1 + q2
            if qc > q_tf_max:
                break
            p2, p1, q2, q1 = p1, pc, q1, qc
            a, b = b, rem
        if q1 >= 1 and p1 >= 1:
            rel_f = abs(abs_v - (p1 / float(q1)) * ln_f) / max(abs_v, 1e-300)
            if rel_f < 1e-12:
                with localcontext() as c50:
                    c50.prec = 50; c50.rounding = ROUND_HALF_EVEN
                    w_cand = (Decimal(p1) / Decimal(q1)) * ln_dec
                    v_dec = Decimal.from_float(abs_v)
                    rel_ex = float(abs(v_dec - w_cand) / max(v_dec, Decimal("1e-300")))
                if rel_ex < best_rel:
                    best_rel = rel_ex
                    best_tup = (sgn * p1, q1, nd, df_c)

    return (best_rel <= 2.5 * U64), best_tup[0], best_tup[1], best_tup[2], best_tup[3], best_rel

def certify_batch_via_posix_awk(
    awk_cmd: List[str],
    oracle_awk_path: Path,
    requests: List[Tuple[str, str, int, int, int, int]]
) -> Dict[str, Tuple[str, str, str]]:
    # 純粋 POSIX awk 基数 10^7 多倍長オラクルを呼び出して全推論結果を28桁文字列へ認証変換
    if not requests:
        return {}
    lines_in = []
    for mode, rid, pv, qv, nd, dfv in requests:
        if mode == "TFIDF":
            lines_in.append(f"TFIDF {rid} {pv} {qv} {nd} {dfv}")
        else:
            lines_in.append(f"RAT {rid} {pv} {qv}")
    proc = subprocess.run(
        awk_cmd + ["-f", str(oracle_awk_path)],
        input="\n".join(lines_in) + "\n",
        text=True, capture_output=True, check=True
    )
    out_map: Dict[str, Tuple[str, str, str]] = {}
    for ln in proc.stdout.strip().splitlines():
        parts = ln.split(",")
        if len(parts) >= 4:
            out_map[parts[0]] = (parts[1], parts[2], parts[3])
    return out_map

def audit_single_column_vertical(col_name: str, raw_tokens: List[str], n_total_rows: int) -> Dict[str, Any]:
    # 単一列 (縦方向数列) に対する Stage 1 ブラインド判別 + Stage 2 推論パラメータ抽出
    parsed = [exact_token_to_rational(t) for t in raw_tokens]
    valid_idx = [i for i, p in enumerate(parsed) if p[0]]
    n_valid = len(valid_idx)

    naive_pq = {i: cf_naive_bounded(parsed[i][1], parsed[i][2], 50_000_000) for i in valid_idx}

    if n_valid < 4:
        return {
            "col_name": col_name, "detected_pattern": "INSUFFICIENT_NUMERIC_ROWS",
            "solver_route": "GATE_5_SAFE_ABSTAIN", "status": "ABSTAINED",
            "n_valid": n_valid, "diag_metric_name": "valid_rows", "diag_metric_val": float(n_valid),
            "records": {}, "naive_pq": naive_pq, "parsed": parsed,
        }

    fvals = [parsed[i][3] for i in valid_idx]
    mean_v = float(np.mean(fvals))
    std_v  = float(np.std(fvals, ddof=1)) if n_valid > 1 else 0.0
    skew_v = float(np.mean(((np.array(fvals) - mean_v) / max(std_v, 1e-15)) ** 3)) if std_v > 0 else 0.0

    # Gate 0: 厳密整数または短い終端10進小数
    if all(parsed[i][2] <= 1_000_000 and parsed[i][4] <= 15 for i in valid_idx):
        recs = {i: ("RAT", parsed[i][1], parsed[i][2], 0, 0) for i in valid_idx}
        return {
            "col_name": col_name, "detected_pattern": "EXACT_INTEGER_OR_SHORT_DECIMAL",
            "solver_route": "GATE_0_DIRECT_EXACT_RAT", "status": "RECOVERED",
            "n_valid": n_valid, "diag_metric_name": "max_exact_den",
            "diag_metric_val": float(max(parsed[i][2] for i in valid_idx)),
            "records": recs, "naive_pq": naive_pq, "parsed": parsed,
        }

    # Gate 1: 二項・粗〜中格子 (部分商異常跳躍 + 列内共通LCM補完)
    jumps = [cf_khinchin_jump_probe(parsed[i][1], parsed[i][2]) for i in valid_idx]
    jump_rate = float(np.mean([j[0] for j in jumps]))
    if jump_rate >= 0.75:
        is_sparse = (0.0 <= mean_v < 0.16) or (abs(skew_v) > 0.28 and mean_v < 0.25)
        pat_name = "BINOMIAL_SPARSE_DIRTY_LATTICE" if is_sparse else "BINOMIAL_SYM_OR_COARSE_LATTICE"
        route_name = "GATE_1A_S1_TUBE_EARLY_STOP_CF" if is_sparse else "GATE_1B_S1_TUBE_EARLY_STOP_CF"
        recs = {}
        lcm_jump = 1
        for idx_pos, row_i in enumerate(valid_idx):
            hit_j, pj, qj, _ = jumps[idx_pos]
            if hit_j and qj >= 1:
                recs[row_i] = ("RAT", pj, qj, 0, 0)
                if lcm_jump <= 1_000_000:
                    lcm_jump = (lcm_jump * qj) // math.gcd(lcm_jump, qj)
        if 1 < lcm_jump <= 500_000:
            for row_i in valid_idx:
                if row_i not in recs:
                    fv = parsed[row_i][3]
                    pk = int(round(fv * lcm_jump))
                    if abs(fv - pk / float(lcm_jump)) <= 5.0e-11 * max(1.0, abs(mean_v)):
                        g = math.gcd(abs(pk), lcm_jump)
                        recs[row_i] = ("RAT", pk // g, lcm_jump // g, 0, 0)
        return {
            "col_name": col_name, "detected_pattern": pat_name,
            "solver_route": route_name, "status": "RECOVERED",
            "n_valid": n_valid, "diag_metric_name": "median_cf_jump",
            "diag_metric_val": float(np.median([j[3] for j in jumps])),
            "records": recs, "naive_pq": naive_pq, "parsed": parsed,
        }

    # Gate 2: 正規・細密共有標本格子 (行間ブロックLCM整合 + S1信頼管)
    blk_size = 12
    lcm_recs, lcm_vals = {}, []
    lcm_blocks_ok, n_blocks = 0, 0
    for start_b in range(0, n_valid, blk_size):
        sub_idx = valid_idx[start_b:start_b + blk_size]
        if len(sub_idx) < 4:
            sub_idx = valid_idx[max(0, n_valid - min(blk_size, n_valid)):n_valid]
        n_blocks += 1
        ok_b, p_b, q_b, lcm_b = cross_row_lcm_tube_block(
            [parsed[i][1] for i in sub_idx],
            [parsed[i][2] for i in sub_idx],
            [parsed[i][3] for i in sub_idx],
        )
        if ok_b:
            lcm_blocks_ok += 1
            lcm_vals.append(lcm_b)
            for r_i, pv, qv in zip(sub_idx, p_b, q_b):
                g = math.gcd(abs(pv), qv)
                lcm_recs[r_i] = ("RAT", pv // g, qv // g, 0, 0)

    if n_blocks > 0 and (lcm_blocks_ok / float(n_blocks)) >= 0.50 and len(lcm_recs) >= 4:
        return {
            "col_name": col_name, "detected_pattern": "NORMAL_FINE_SHARED_LATTICE_DIRTY",
            "solver_route": "GATE_2_CROSS_ROW_LCM_TUBE_CF", "status": "RECOVERED",
            "n_valid": n_valid, "diag_metric_name": "median_block_lcm",
            "diag_metric_val": float(np.median(lcm_vals)) if lcm_vals else 0.0,
            "records": lcm_recs, "naive_pq": naive_pq, "parsed": parsed,
        }

    # Gate 3V: 縦方向・巨大共通分母ベクトル (無分数整数 LLL + 未学習ホールドアウト行検定)
    lll_recs, lll_rhos = {}, []
    lll_blocks_ok, n_lll_blocks = 0, 0
    for start_b in range(0, n_valid, blk_size):
        sub_idx = valid_idx[start_b:start_b + blk_size]
        if len(sub_idx) < 6:
            if n_valid >= 6:
                sub_idx = valid_idx[max(0, n_valid - min(blk_size, n_valid)):n_valid]
            else:
                continue
        n_lll_blocks += 1
        k_fit = min(8, len(sub_idx) - 2) if len(sub_idx) >= 8 else len(sub_idx)
        fit_idx, hold_idx = sub_idx[:k_fit], sub_idx[k_fit:]

        rho_v, q_hat, _ = fraction_free_lll_simultaneous(
            [parsed[i][1] for i in fit_idx],
            [parsed[i][2] for i in fit_idx],
            q_max_est=2 * 10**14
        )
        lll_rhos.append(rho_v)
        rho_thresh = 0.25 if len(hold_idx) >= 2 else 0.005
        if rho_v < rho_thresh and q_hat > 1:
            cand_p_all = [
                (q_hat * parsed[i][1] + parsed[i][2] // 2) // parsed[i][2]
                if parsed[i][1] >= 0 else -((q_hat * (-parsed[i][1]) + parsed[i][2] // 2) // parsed[i][2])
                for i in sub_idx
            ]
            hold_ok = all(
                abs(float(cand_p_all[pos_h]) / float(q_hat) - parsed[sub_idx[pos_h]][3])
                <= 1.5 * max(abs(parsed[sub_idx[pos_h]][3]), 1e-300) * U64
                for pos_h in range(k_fit, len(sub_idx))
            )
            if hold_ok:
                lll_blocks_ok += 1
                for r_i, pi in zip(sub_idx, cand_p_all):
                    g = math.gcd(abs(pi), q_hat)
                    lll_recs[r_i] = ("RAT", pi // g, q_hat // g, 0, 0)

    if n_lll_blocks > 0 and lll_blocks_ok >= 1 and len(lll_recs) >= 0.5 * n_valid:
        return {
            "col_name": col_name, "detected_pattern": "NORMAL_LARGE_Q_VERTICAL_VECTOR",
            "solver_route": "GATE_3V_FRACTION_FREE_INTEGER_LLL", "status": "RECOVERED",
            "n_valid": n_valid, "diag_metric_name": "median_rho_LLL",
            "diag_metric_val": float(np.median(lll_rhos)) if lll_rhos else 1.0,
            "records": lll_recs, "naive_pq": naive_pq, "parsed": parsed,
        }

    # Gate 4: 超越TF-IDF対数列 (対数基底・商連分数ふるい)
    nd_cands = [48] if n_total_rows == 48 else [n_total_rows, 48, 64, 100]
    log_cache = build_log_basis_cache(nd_cands)
    tf_hits = [tfidf_log_sieve_element(parsed[i][3], log_cache) for i in valid_idx]
    tf_hit_rate = float(np.mean([h[0] for h in tf_hits]))
    if tf_hit_rate >= 0.75:
        tf_recs = {
            valid_idx[idx_p]: ("TFIDF", h[1], h[2], h[3], h[4])
            for idx_p, h in enumerate(tf_hits) if h[0]
        }
        return {
            "col_name": col_name, "detected_pattern": "TRANSCENDENTAL_TFIDF_LOG_WEIGHT",
            "solver_route": "GATE_4_QUOTIENT_CF_LOG_SIEVE", "status": "RECOVERED",
            "n_valid": n_valid, "diag_metric_name": "tfidf_sieve_hit_rate",
            "diag_metric_val": tf_hit_rate,
            "records": tf_recs, "naive_pq": naive_pq, "parsed": parsed,
        }

    # Gate 5: 連続実数または単列非識別 -> 安全棄却 (ハルシネーション防止ゲート)
    return {
        "col_name": col_name, "detected_pattern": "CONTINUOUS_OR_UNCOUPLED_REAL",
        "solver_route": "GATE_5_SAFE_ABSTAIN", "status": "ABSTAINED",
        "n_valid": n_valid, "diag_metric_name": "median_rho_LLL",
        "diag_metric_val": float(np.median(lll_rhos)) if lll_rhos else 1.25,
        "records": {}, "naive_pq": naive_pq, "parsed": parsed,
    }

def discover_and_solve_horizontal_coupled_columns(
    col_results: Dict[str, Dict[str, Any]],
    coupled_cfg: Dict[str, Any],
    n_rows: int,
) -> List[List[str]]:
    # 複数列同時選択時の横方向・共通分母ベクトル自動クラスタリング & 無分数整数 LLL 復元
    mode = coupled_cfg.get("mode", "AUTO")
    if mode == "NONE":
        return []

    candidate_groups: List[List[str]] = []
    if mode == "EXPLICIT":
        for grp in coupled_cfg.get("explicit_groups", []):
            valid_grp = [c for c in grp if c in col_results]
            if len(valid_grp) >= 2:
                candidate_groups.append(valid_grp)
    else:
        abstained_cols = [c for c, res in col_results.items() if res["status"] == "ABSTAINED" and res["n_valid"] >= 4]
        if len(abstained_cols) >= 2:
            sample_rows = list(range(min(8, n_rows)))
            adj: Dict[str, set] = {c: set() for c in abstained_cols}
            for i_a in range(len(abstained_cols)):
                for i_b in range(i_a + 1, len(abstained_cols)):
                    ca, cb = abstained_cols[i_a], abstained_cols[i_b]
                    pa, pb = col_results[ca]["parsed"], col_results[cb]["parsed"]
                    pair_rhos = []
                    for r_i in sample_rows:
                        if r_i < len(pa) and r_i < len(pb) and pa[r_i][0] and pb[r_i][0]:
                            rho_ab, q_ab, _ = fraction_free_lll_simultaneous(
                                [pa[r_i][1], pb[r_i][1]],
                                [pa[r_i][2], pb[r_i][2]],
                                q_max_est=5 * 10**10
                            )
                            if q_ab > 1:
                                pair_rhos.append(rho_ab)
                    if pair_rhos and float(np.median(pair_rhos)) < 0.12:
                        adj[ca].add(cb)
                        adj[cb].add(ca)

            visited = set()
            for c_start in abstained_cols:
                if c_start in visited or not adj[c_start]:
                    continue
                comp, stack = [], [c_start]
                while stack:
                    cur = stack.pop()
                    if cur not in visited:
                        visited.add(cur)
                        comp.append(cur)
                        stack.extend(adj[cur] - visited)
                comp_ordered = [c for c in abstained_cols if c in comp]
                if len(comp_ordered) >= 2:
                    candidate_groups.append(comp_ordered)

    verified_groups: List[List[str]] = []
    for grp in candidate_groups:
        K_g = len(grp)
        q_cap = 10**11 if K_g <= 3 else (5 * 10**12 if K_g <= 5 else 2 * 10**14)
        rho_gate = 0.03 if K_g == 2 else (0.08 if K_g <= 4 else 0.20)

        row_solutions: Dict[int, Tuple[float, int, List[int]]] = {}
        rhos_grp = []
        for r_i in range(n_rows):
            row_parsed = [col_results[c]["parsed"][r_i] for c in grp]
            if not all(p[0] for p in row_parsed):
                continue
            nums_r = [p[1] for p in row_parsed]
            dens_r = [p[2] for p in row_parsed]
            fvs_r  = [p[3] for p in row_parsed]
            rho_r, q_r, p_vec_r = fraction_free_lll_simultaneous(nums_r, dens_r, q_max_est=q_cap)
            rhos_grp.append(rho_r)
            if rho_r < rho_gate and q_r > 1:
                bit_ok = all(
                    abs(float(p_vec_r[j]) / float(q_r) - fvs_r[j]) <= 1.5 * max(abs(fvs_r[j]), 1e-300) * U64
                    for j in range(K_g)
                )
                if bit_ok:
                    row_solutions[r_i] = (rho_r, q_r, p_vec_r)

        if rhos_grp and len(row_solutions) >= 0.5 * n_rows:
            med_rho_g = float(np.median(rhos_grp))
            verified_groups.append(grp)
            grp_tag = "+".join(grp)
            for j_col, c_name in enumerate(grp):
                recs_c = {}
                for r_i, (_, q_r, p_vec_r) in row_solutions.items():
                    pv = p_vec_r[j_col]
                    g = math.gcd(abs(pv), q_r)
                    recs_c[r_i] = ("RAT", pv // g, q_r // g, 0, 0)
                col_results[c_name]["detected_pattern"] = f"COUPLED_MULTICOL_LARGE_Q_VECTOR (K={K_g})"
                col_results[c_name]["solver_route"] = "GATE_3H_HORIZONTAL_MULTICOL_LLL"
                col_results[c_name]["status"] = "RECOVERED"
                col_results[c_name]["diag_metric_name"] = "median_horiz_rho_LLL"
                col_results[c_name]["diag_metric_val"] = med_rho_g
                col_results[c_name]["coupled_group"] = grp_tag
                col_results[c_name]["records"] = recs_c

    return verified_groups
