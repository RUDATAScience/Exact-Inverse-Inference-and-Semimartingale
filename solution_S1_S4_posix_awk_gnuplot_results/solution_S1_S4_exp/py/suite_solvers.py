import math
import numpy as np
from decimal import Decimal, Context, ROUND_HALF_EVEN

CTX_50 = Context(prec=50, rounding=ROUND_HALF_EVEN)
CTX_36 = Context(prec=36, rounding=ROUND_HALF_EVEN)
CTX_28 = Context(prec=28, rounding=ROUND_HALF_EVEN)

def exact_rat_round_sci_int(P: int, Q: int, p: int) -> str:
    """有理数 P/Q を浮動小数点非経由の純整数除算で 10進 p 桁へ最近接偶数丸め"""
    if P == 0:
        z = "0" + ("." + "0" * (p - 1) if p > 1 else "")
        return f"{z}e+00"
    sgn = "-" if (P < 0) ^ (Q < 0) else ""
    u, v = abs(P), abs(Q)
    exp10 = len(str(u)) - len(str(v))
    if exp10 >= 0:
        if u < v * (10 ** exp10):
            exp10 -= 1
    else:
        if u * (10 ** (-exp10)) < v:
            exp10 -= 1
    shift = (p - 1) - exp10
    if shift >= 0:
        num, den = u * (10 ** shift), v
    else:
        num, den = u, v * (10 ** (-shift))
    quo, rem = divmod(num, den)
    cmp2 = 2 * rem
    if cmp2 > den or (cmp2 == den and (quo & 1) == 1):
        quo += 1
    if quo == 10 ** p:
        quo //= 10
        exp10 += 1
    s = str(quo)
    out = sgn + s[0] + ("." + s[1:] if p > 1 else "")
    esgn = "-" if exp10 < 0 else "+"
    return f"{out}e{esgn}{abs(exp10):02d}"

def parse_sci_to_exact_rat(sci_str: str):
    """指数表記文字列 '[-]d.ddde+ee' を厳密整数比 (num, den) に無誤差変換"""
    s = sci_str.strip()
    sgn = -1 if s.startswith("-") else 1
    if s[0] in "+-":
        s = s[1:]
    mant, exp_s = s.split("e")
    exp10 = int(exp_s)
    if "." in mant:
        ip, fp = mant.split(".")
        digits, shift = ip + fp, exp10 - len(fp)
    else:
        digits, shift = mant, exp10
    val = int(digits) * sgn
    return (val * (10 ** shift), 1) if shift >= 0 else (val, 10 ** (-shift))

# ==============================================================================
# 1. [S1 ソルバー] 単純打ち切り連分数 vs セミマルチンゲール信頼管・早期停止連分数
# ==============================================================================
def cf_convergents_bounded(num: int, den: int, q_max: int):
    """分母上界 q_j <= q_max 以下のすべての主近似分数列 [(p_j, q_j), ...] を純整数生成"""
    if num == 0:
        return [(0, 1)]
    sgn = -1 if (num < 0) ^ (den < 0) else 1
    a, b = abs(num), abs(den)
    p2, p1 = 0, 1
    q2, q1 = 1, 0
    convs = []
    while b != 0:
        quo, rem = divmod(a, b)
        pc = quo * p1 + p2
        qc = quo * q1 + q2
        if qc > q_max:
            break
        convs.append((sgn * pc, qc))
        p2, p1 = p1, pc
        q2, q1 = q1, qc
        a, b = b, rem
    return convs if convs else [(0, 1)]

def cf_naive_lemma1(num: int, den: int, q_max: int):
    """補題1の単純連分数: 0.5-ulp 理想丸めを仮定して q_j <= q_max の終端項まで展開"""
    return cf_convergents_bounded(num, den, q_max)[-1]

def cf_semimartingale_tube(num: int, den: int, q_max: int, eta_num: int, eta_den: int):
    """
    S1 解決アルゴリズム (定理2 x 定理1 結合: Morozov-Diophantine 早期停止連分数):
    順計算の丸め誤差上界 (ドリフト + Freedman拡散半径) eta = eta_num / eta_den に対し、
    信頼管 |num/den - p_j/q_j| <= eta_num/eta_den に最初に入った最小分母の主近似分数で停止する。
    判定はすべて厳密整数交叉乗算 |num*q_j - p_j*den| * eta_den <= eta_num * den * q_j で行う。
    """
    convs = cf_convergents_bounded(num, den, q_max)
    if eta_num <= 0:
        return convs[-1]
    for pc, qc in convs:
        if qc >= 1 and abs(num * qc - pc * den) * eta_den <= eta_num * den * qc:
            return pc, qc
    return convs[-1]

# ==============================================================================
# 2. [S2 ソルバー] 無分数整数 Gram-Schmidt LLL 同時ディオファントス近似
#                  (de Weger 1987 / Cohen Alg. 2.6.7 完全整数実装)
# ==============================================================================
def exact_lll_simultaneous(num_list, den_list, q_max: int, delta_num: int = 3, delta_den: int = 4):
    """
    未知の共通分母 Q <= q_max を共有する K 個の丸め出力 x_i = num_i / den_i から、
    (K+1)次元整数格子を構成し、浮動小数点を一切使わない無分数整数 Gram-Schmidt LLL法により
    単一倍精度限界 (Q > 2^26) および 28桁スカラー限界 (Q > 2.2e13) を超えて厳密な (Q, P_1..P_K) を復元。
    """
    K = len(num_list)
    if K == 1:
        p1, q1 = cf_naive_lemma1(num_list[0], den_list[0], q_max)
        return q1, [p1]

    lcm_den = 1
    for d in den_list:
        lcm_den = (lcm_den * d) // math.gcd(lcm_den, d)

    if lcm_den <= 10 ** 34:
        W = lcm_den * max(1, (2 * q_max) // lcm_den + 1)
        scaled_nums = [num_i * (W // den_i) for num_i, den_i in zip(num_list, den_list)]
    else:
        W = 10 ** 32
        scaled_nums = [(num_i * W + den_i // 2) // den_i for num_i, den_i in zip(num_list, den_list)]

    max_den = max(den_list)
    C0 = max(1, W // (2 * max_den))

    n_dim = K + 1
    B = [[C0] + scaled_nums]
    for i in range(K):
        row = [0] * n_dim
        row[i + 1] = -W
        B.append(row)

    # 無分数整数 Gram-Schmidt 行列式列 d[0..n_dim] と 整数射影分子 lam[i][j] の初期化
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

    def red_step(k_idx, l_idx):
        if 2 * abs(lam[k_idx][l_idx]) > d[l_idx + 1]:
            nr, dr = lam[k_idx][l_idx], d[l_idx + 1]
            qr = (2 * nr + dr) // (2 * dr) if nr >= 0 else -((2 * (-nr) + dr) // (2 * dr))
            if qr != 0:
                B[k_idx] = [B[k_idx][c] - qr * B[l_idx][c] for c in range(n_dim)]
                lam[k_idx][l_idx] -= qr * d[l_idx + 1]
                for idx_m in range(l_idx):
                    lam[k_idx][idx_m] -= qr * lam[l_idx][idx_m]

    def swap_step(k_idx):
        B[k_idx], B[k_idx - 1] = B[k_idx - 1], B[k_idx]
        for j_idx in range(k_idx - 1):
            lam[k_idx][j_idx], lam[k_idx - 1][j_idx] = lam[k_idx - 1][j_idx], lam[k_idx][j_idx]
        lam_k = lam[k_idx][k_idx - 1]
        B_val = (d[k_idx - 1] * d[k_idx + 1] + lam_k * lam_k) // d[k_idx]
        for i_idx in range(k_idx + 1, n_dim):
            t_val = lam[i_idx][k_idx]
            lam[i_idx][k_idx] = (d[k_idx + 1] * lam[i_idx][k_idx - 1] - lam_k * t_val) // d[k_idx]
            lam[i_idx][k_idx - 1] = (B_val * t_val + lam_k * lam[i_idx][k_idx]) // d[k_idx + 1]
        d[k_idx] = B_val

    k = 1
    while k < n_dim:
        red_step(k, k - 1)
        lhs = delta_den * (d[k + 1] * d[k - 1] + lam[k][k - 1] * lam[k][k - 1])
        rhs = delta_num * (d[k] * d[k])
        if lhs < rhs:
            swap_step(k)
            k = max(1, k - 1)
        else:
            for l in range(k - 2, -1, -1):
                red_step(k, l)
            k += 1

    best_q = 1
    best_p_vec = [0] * K
    best_err_num = None
    best_err_den = 1
    for row in B:
        if row[0] == 0:
            continue
        q_cand = abs(row[0]) // C0
        if 1 <= q_cand <= q_max:
            p_cands = []
            max_e_num, max_e_den = 0, 1
            for num_i, den_i in zip(num_list, den_list):
                if num_i >= 0:
                    pi = (q_cand * num_i + den_i // 2) // den_i
                else:
                    pi = -((q_cand * (-num_i) + den_i // 2) // den_i)
                p_cands.append(pi)
                en = abs(num_i * q_cand - pi * den_i)
                ed = den_i * q_cand
                if en * max_e_den > max_e_num * ed:
                    max_e_num, max_e_den = en, ed
            if best_err_num is None or max_e_num * best_err_den < best_err_num * max_e_den:
                best_err_num, best_err_den = max_e_num, max_e_den
                best_q = q_cand
                best_p_vec = p_cands

    g_all = best_q
    for pv in best_p_vec:
        g_all = math.gcd(g_all, abs(pv))
    if g_all > 1:
        best_q //= g_all
        best_p_vec = [pv // g_all for pv in best_p_vec]
    return best_q, best_p_vec

# ==============================================================================
# 3. [S3 ソルバー] 対数基底・商連分数超越ふるい (TF-IDF / 対数統計量 28桁復元)
# ==============================================================================
def precompute_ln_basis(N_doc: int):
    """コーパス文書数 N_doc に対する 50桁精度の対数基底 {df: ln(N_doc / df)} を事前計算"""
    dN = Decimal(N_doc)
    return {df_c: CTX_50.ln(CTX_50.divide(dN, Decimal(df_c))) for df_c in range(1, N_doc)}

def tfidf_quotient_cf_sieve(w_obs_sci: str, N_doc: int, q_tf_max: int, ln_basis: dict = None):
    """
    丸められた超越TF-IDF観測値 w_tilde approx (P_tf / Q_tf) * ln(N_doc / df) から
    商連分数展開 + ディオファントス残差最小化により (P_tf, Q_tf, df) を同定し 28桁真値を再構成。
    """
    wn, wd = parse_sci_to_exact_rat(w_obs_sci)
    if wn == 0:
        return 0, 1, 1, "0." + "0" * 27 + "e+00"
    w_dec = CTX_50.divide(Decimal(wn), Decimal(wd))
    if ln_basis is None:
        ln_basis = precompute_ln_basis(N_doc)

    best_res = None
    best_tuple = (0, 1, 1)
    for df_c, ln_c in ln_basis.items():
        ratio_dec = CTX_50.divide(w_dec, ln_c)
        r_sci = f"{CTX_36.create_decimal(ratio_dec):.35e}"
        rn, rd = parse_sci_to_exact_rat(r_sci)
        pc, qc = cf_naive_lemma1(rn, rd, q_tf_max)
        if qc <= 0 or pc <= 0:
            continue
        pred_w = CTX_50.multiply(CTX_50.divide(Decimal(pc), Decimal(qc)), ln_c)
        res = abs(w_dec - pred_w)
        if best_res is None or res < best_res:
            best_res = res
            best_tuple = (pc, qc, df_c)

    bp, bq, bdf = best_tuple
    w28 = CTX_28.create_decimal(CTX_50.multiply(CTX_50.divide(Decimal(bp), Decimal(bq)), ln_basis[bdf]))
    m_s, e_s = f"{w28:.27e}".split("e")
    e_i = int(e_s)
    sci28 = f"{m_s}e{'-' if e_i < 0 else '+'}{abs(e_i):02d}"
    return bp, bq, bdf, sci28

# ==============================================================================
# 4. [S4 & 共通統計ヘルパー] 確率的丸め・ペアワイズ木加算・MCSE 評価器
# ==============================================================================
def sr_f64_to_f32(x64: np.ndarray, rng) -> np.ndarray:
    """IEEE 754 binary32 ビット厳密・確率的丸め (Stochastic Rounding)"""
    bits64 = x64.view(np.uint64)
    low29  = bits64 & np.uint64((1 << 29) - 1)
    r29    = rng.integers(0, 1 << 29, size=x64.shape, dtype=np.uint64)
    bumped = (bits64 - low29) + np.where(low29 > r29, np.uint64(1 << 29), np.uint64(0))
    return bumped.view(np.float64).astype(np.float32)

def pairwise_sum_f32(X32_mat: np.ndarray) -> np.ndarray:
    """軸0 (項方向) の再帰的二分木ペアワイズ加算"""
    pw = X32_mat.copy()
    L = pw.shape[0]
    while L > 1:
        half = L // 2
        pw[:half] = np.float32(pw[:2 * half:2] + pw[1:2 * half:2])
        if L % 2 == 1:
            pw[half] = pw[L - 1]
            L = half + 1
        else:
            L = half
    return pw[0]

def mcse_binomial_pct(p_pct: float, T: int) -> float:
    """パーセント表記の二項比率 (0..100%) に対する MCSE (%)"""
    p = min(1.0, max(0.0, float(p_pct) / 100.0))
    return 100.0 * math.sqrt(p * (1.0 - p) / max(1, int(T)))

def mcse_mean(arr: np.ndarray) -> float:
    """連続変数の標本平均に対する MCSE = SD / sqrt(T)"""
    if len(arr) <= 1:
        return 0.0
    return float(np.std(arr, ddof=1) / math.sqrt(len(arr)))
