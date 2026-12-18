# exact_28d_rational_oracle.awk : Strictly POSIX Base-10^7 28-Digit Oracle
BEGIN {
    BASE = 10000000
    LOGB = 7
    SCALE_DEC = 36
    fp_init_scale()
}
function clear_bi(A,    k) {
    for (k in A) delete A[k]
}
function bi_norm(A,    L) {
    L = A[0]
    while (L > 1 && A[L] == 0) { delete A[L]; L-- }
    A[0] = L
    if (L == 1 && A[1] == 0) A["sign"] = 1
}
function bi_from_str(s, A,    n, i, pos, chunk, sign) {
    clear_bi(A)
    gsub(/^[ \t\r\n]+|[ \t\r\n]+$/, "", s)
    sign = 1
    if (substr(s, 1, 1) == "-") { sign = -1; s = substr(s, 2) }
    else if (substr(s, 1, 1) == "+") { s = substr(s, 2) }
    sub(/^0+/, "", s)
    if (s == "") { A[0] = 1; A[1] = 0; A["sign"] = 1; return }
    n = length(s); i = 0; pos = n
    while (pos > 0) {
        i++
        if (pos > LOGB) { chunk = substr(s, pos - LOGB + 1, LOGB); pos -= LOGB }
        else { chunk = substr(s, 1, pos); pos = 0 }
        A[i] = chunk + 0
    }
    A[0] = i; A["sign"] = sign; bi_norm(A)
}
function bi_copy(S, D,    i) {
    clear_bi(D); D[0] = S[0]; D["sign"] = S["sign"]
    for (i = 1; i <= S[0]; i++) D[i] = S[i]
}
function bi_to_str(A,    s, i) {
    bi_norm(A)
    s = (A["sign"] < 0 && !(A[0] == 1 && A[1] == 0)) ? "-" : ""
    s = s sprintf("%d", A[A[0]])
    for (i = A[0] - 1; i >= 1; i--) s = s sprintf("%07d", A[i])
    return s
}
function bi_cmp_abs(A, B,    i) {
    if (A[0] != B[0]) return (A[0] > B[0]) ? 1 : -1
    for (i = A[0]; i >= 1; i--) if (A[i] != B[i]) return (A[i] > B[i]) ? 1 : -1
    return 0
}
function bi_is_zero(A) { return (A[0] == 1 && A[1] == 0) }
function bi_add_abs(A, B, C,    L, i, carry, t, ai, bv, TMP) {
    L = (A[0] > B[0]) ? A[0] : B[0]; carry = 0
    for (i = 1; i <= L; i++) {
        ai = (i <= A[0]) ? A[i] : 0; bv = (i <= B[0]) ? B[i] : 0
        t = ai + bv + carry
        if (t >= BASE) { TMP[i] = t - BASE; carry = 1 } else { TMP[i] = t; carry = 0 }
    }
    if (carry > 0) { L++; TMP[L] = carry }
    clear_bi(C); C[0] = L; C["sign"] = 1
    for (i = 1; i <= L; i++) C[i] = TMP[i]
    bi_norm(C)
}
function bi_sub_abs(A, B, C,    L, i, borrow, t, bv, TMP) {
    L = A[0]; borrow = 0
    for (i = 1; i <= L; i++) {
        bv = (i <= B[0]) ? B[i] : 0
        t = A[i] - bv - borrow
        if (t < 0) { TMP[i] = t + BASE; borrow = 1 } else { TMP[i] = t; borrow = 0 }
    }
    clear_bi(C); C[0] = L; C["sign"] = 1
    for (i = 1; i <= L; i++) C[i] = TMP[i]
    bi_norm(C)
}
function bi_add(A, B, C,    cmp, sA, sB) {
    sA = A["sign"]; sB = B["sign"]
    if (sA == sB) { bi_add_abs(A, B, C); C["sign"] = sA }
    else {
        cmp = bi_cmp_abs(A, B)
        if (cmp == 0) bi_from_str("0", C)
        else if (cmp > 0) { bi_sub_abs(A, B, C); C["sign"] = sA }
        else { bi_sub_abs(B, A, C); C["sign"] = sB }
    }
    bi_norm(C)
}
function bi_sub(A, B, C,    NB) { bi_copy(B, NB); NB["sign"] = -NB["sign"]; bi_add(A, NB, C) }
function bi_mul(A, B, C,    LA, LB, LC, i, j, carry, t, q, TMP) {
    if (bi_is_zero(A) || bi_is_zero(B)) { bi_from_str("0", C); return }
    LA = A[0]; LB = B[0]; LC = LA + LB
    for (i = 1; i <= LC; i++) TMP[i] = 0
    for (i = 1; i <= LA; i++) {
        carry = 0
        for (j = 1; j <= LB; j++) {
            t = TMP[i + j - 1] + A[i] * B[j] + carry
            q = int(t / BASE); TMP[i + j - 1] = t - q * BASE; carry = q
        }
        if (carry > 0) TMP[i + LB] += carry
    }
    clear_bi(C); C[0] = LC; C["sign"] = (A["sign"] == B["sign"]) ? 1 : -1
    for (i = 1; i <= LC; i++) C[i] = TMP[i]
    bi_norm(C)
}
function bi_mul_small(A, m, C,    i, carry, t, q, TMP, sm) {
    if (m == 0 || bi_is_zero(A)) { bi_from_str("0", C); return }
    sm = (m < 0) ? -1 : 1; if (m < 0) m = -m; carry = 0
    for (i = 1; i <= A[0]; i++) {
        t = A[i] * m + carry; q = int(t / BASE); TMP[i] = t - q * BASE; carry = q
    }
    clear_bi(C); C[0] = A[0]
    for (i = 1; i <= A[0]; i++) C[i] = TMP[i]
    while (carry > 0) { C[0]++; q = int(carry / BASE); C[C[0]] = carry - q * BASE; carry = q }
    C["sign"] = (A["sign"] == sm) ? 1 : -1; bi_norm(C)
}
function bi_divmod_abs(A, B, Q, R,    cmp, i, ch, d, lo, hi, mid, T1, T2, sA, lenS, qstr) {
    cmp = bi_cmp_abs(A, B)
    if (cmp < 0) { bi_from_str("0", Q); bi_copy(A, R); R["sign"] = 1; return }
    if (cmp == 0) { bi_from_str("1", Q); bi_from_str("0", R); return }
    sA = bi_to_str(A); if (substr(sA, 1, 1) == "-") sA = substr(sA, 2)
    lenS = length(sA); bi_from_str("0", R); qstr = ""
    for (i = 1; i <= lenS; i++) {
        ch = substr(sA, i, 1) + 0
        bi_mul_small(R, 10, T1); bi_from_str(ch "", T2); bi_add_abs(T1, T2, R)
        if (bi_cmp_abs(R, B) < 0) { qstr = qstr "0" }
        else {
            lo = 1; hi = 9; d = 1
            while (lo <= hi) {
                mid = int((lo + hi) / 2); bi_mul_small(B, mid, T1)
                if (bi_cmp_abs(T1, R) <= 0) { d = mid; lo = mid + 1 } else hi = mid - 1
            }
            qstr = qstr d
            bi_mul_small(B, d, T1); bi_sub_abs(R, T1, T2); bi_copy(T2, R)
        }
    }
    bi_from_str(qstr, Q)
}
function bi_gcd(A, B, G,    X, Y, Q, R) {
    bi_copy(A, X); X["sign"] = 1; bi_copy(B, Y); Y["sign"] = 1
    while (!bi_is_zero(Y)) { bi_divmod_abs(X, Y, Q, R); bi_copy(Y, X); bi_copy(R, Y) }
    bi_copy(X, G)
}
function rat_round_sci(P, Q, p,    sgn, U, V, QUO, REM, sQ, digits, exp10, T1, T2, d, lo, hi, mid, c2, cmp_half, last_d, carry, i, arr, out, esgn, eabs) {
    if (bi_is_zero(P)) {
        out = "0"; if (p > 1) { out = out "."; for (i = 2; i <= p; i++) out = out "0" }
        return out "e+00"
    }
    sgn = (P["sign"] == Q["sign"]) ? "" : "-"
    bi_copy(P, U); U["sign"] = 1; bi_copy(Q, V); V["sign"] = 1
    bi_divmod_abs(U, V, QUO, REM); digits = ""
    if (!bi_is_zero(QUO)) { sQ = bi_to_str(QUO); exp10 = length(sQ) - 1; digits = sQ }
    else {
        exp10 = -1
        while (digits == "") {
            bi_mul_small(REM, 10, T1); bi_copy(T1, REM)
            if (bi_cmp_abs(REM, V) < 0) exp10--
            else {
                lo = 1; hi = 9; d = 1
                while (lo <= hi) {
                    mid = int((lo + hi) / 2); bi_mul_small(V, mid, T1)
                    if (bi_cmp_abs(T1, REM) <= 0) { d = mid; lo = mid + 1 } else hi = mid - 1
                }
                digits = d ""; bi_mul_small(V, d, T1); bi_sub_abs(REM, T1, T2); bi_copy(T2, REM)
            }
        }
    }
    if (length(digits) > p) {
        bi_copy(V, T1)
        for (i = 1; i <= exp10 - p + 1; i++) { bi_mul_small(T1, 10, T2); bi_copy(T2, T1) }
        bi_divmod_abs(U, T1, QUO, REM); digits = bi_to_str(QUO); bi_copy(T1, V)
    } else {
        while (length(digits) < p) {
            bi_mul_small(REM, 10, T1); bi_copy(T1, REM)
            if (bi_cmp_abs(REM, V) < 0) digits = digits "0"
            else {
                lo = 1; hi = 9; d = 1
                while (lo <= hi) {
                    mid = int((lo + hi) / 2); bi_mul_small(V, mid, T1)
                    if (bi_cmp_abs(T1, REM) <= 0) { d = mid; lo = mid + 1 } else hi = mid - 1
                }
                digits = digits d; bi_mul_small(V, d, T1); bi_sub_abs(REM, T1, T2); bi_copy(T2, REM)
            }
        }
    }
    bi_mul_small(REM, 2, c2); cmp_half = bi_cmp_abs(c2, V); last_d = substr(digits, p, 1) + 0
    carry = (cmp_half > 0 || (cmp_half == 0 && (last_d % 2 == 1))) ? 1 : 0
    for (i = p; i >= 1; i--) {
        arr[i] = substr(digits, i, 1) + 0 + carry
        if (arr[i] == 10) { arr[i] = 0; carry = 1 } else carry = 0
    }
    if (carry == 1) { exp10++; arr[1] = 1; for (i = 2; i <= p; i++) arr[i] = 0 }
    out = sgn arr[1]; if (p > 1) { out = out "."; for (i = 2; i <= p; i++) out = out arr[i] }
    esgn = (exp10 < 0) ? "-" : "+"; eabs = (exp10 < 0) ? -exp10 : exp10
    return out sprintf("e%s%02d", esgn, eabs)
}
function fp_init_scale(    s, i) {
    s = "1"; for (i = 1; i <= SCALE_DEC; i++) s = s "0"
    bi_from_str(s, FP_ONE)
    bi_from_str("693147180559945309417232121458176568", FP_LN2)
    bi_from_str("500000000000000000000000000000000000", FP_HALF)
}
function fp_mul(A, B, OUT,    T1, T2, Q, R) {
    bi_mul(A, B, T1); T1["sign"] = 1; bi_add_abs(T1, FP_HALF, T2)
    bi_divmod_abs(T2, FP_ONE, Q, R); Q["sign"] = (A["sign"] == B["sign"]) ? 1 : -1
    bi_copy(Q, OUT); bi_norm(OUT)
}
function fp_div(A, B, OUT,    T1, Q, R) {
    bi_mul(A, FP_ONE, T1); T1["sign"] = 1
    bi_divmod_abs(T1, B, Q, R); Q["sign"] = (A["sign"] == B["sign"]) ? 1 : -1
    bi_copy(Q, OUT); bi_norm(OUT)
}
function fp_ln_rat(P_IN, Q_IN, OUT_FP,    P, Q, k, T1, TWO_P, THREE_Q, NUM, DEN, Z_FP, Z2_FP, POW_FP, TERM, SUM_FP, m, DIV_BI, REM) {
    bi_copy(P_IN, P); P["sign"] = 1; bi_copy(Q_IN, Q); Q["sign"] = 1; k = 0
    while (1) {
        bi_mul_small(Q, 2, T1)
        if (bi_cmp_abs(P, T1) >= 0) { bi_copy(T1, Q); k++ } else break
    }
    while (bi_cmp_abs(P, Q) < 0) { bi_mul_small(P, 2, T1); bi_copy(T1, P); k-- }
    bi_mul_small(P, 2, TWO_P); bi_mul_small(Q, 3, THREE_Q)
    if (bi_cmp_abs(TWO_P, THREE_Q) > 0) { bi_mul_small(Q, 2, T1); bi_copy(T1, Q); k++ }
    bi_sub(P, Q, NUM); bi_add(P, Q, DEN); fp_div(NUM, DEN, Z_FP); fp_mul(Z_FP, Z_FP, Z2_FP)
    bi_copy(Z_FP, POW_FP); bi_copy(Z_FP, SUM_FP)
    for (m = 1; m <= 45; m++) {
        fp_mul(POW_FP, Z2_FP, T1); bi_copy(T1, POW_FP)
        bi_from_str((2 * m + 1) "", DIV_BI)
        bi_divmod_abs(POW_FP, DIV_BI, TERM, REM); TERM["sign"] = POW_FP["sign"]
        if (bi_is_zero(TERM)) break
        bi_add(SUM_FP, TERM, T1); bi_copy(T1, SUM_FP)
    }
    bi_mul_small(SUM_FP, 2, T1); bi_copy(T1, SUM_FP)
    if (k != 0) { bi_mul_small(FP_LN2, k, T1); bi_add(SUM_FP, T1, OUT_FP) }
    else bi_copy(SUM_FP, OUT_FP)
}

$1 == "RAT" {
    rec_id = $2; bi_from_str($3, P_RAW); bi_from_str($4, Q_RAW)
    s_out = (P_RAW["sign"] == Q_RAW["sign"]) ? 1 : -1
    P_RAW["sign"] = 1; Q_RAW["sign"] = 1
    bi_gcd(P_RAW, Q_RAW, G)
    bi_divmod_abs(P_RAW, G, P_RED, R1); bi_divmod_abs(Q_RAW, G, Q_RED, R2)
    P_RED["sign"] = s_out
    printf("%s,%s,%s,%s\n", rec_id, bi_to_str(P_RED), bi_to_str(Q_RED), rat_round_sci(P_RED, Q_RED, 28))
}

$1 == "TFIDF" {
    rec_id = $2; bi_from_str($3, P_TF); bi_from_str($4, Q_TF); bi_from_str($5, NDOC); bi_from_str($6, DFV)
    bi_gcd(P_TF, Q_TF, G1)
    bi_divmod_abs(P_TF, G1, PR, R1); bi_divmod_abs(Q_TF, G1, QR, R2)
    fp_ln_rat(NDOC, DFV, LN_FP)
    bi_mul(PR, LN_FP, NUM_W); bi_mul(QR, FP_ONE, DEN_W)
    printf("%s,%s,%s,%s\n", rec_id, bi_to_str(PR), bi_to_str(QR), rat_round_sci(NUM_W, DEN_W, 28))
}
