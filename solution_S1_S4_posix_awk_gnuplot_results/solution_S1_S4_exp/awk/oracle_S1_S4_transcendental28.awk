# Pure POSIX awk Base-10^7 BigInt, 28-Digit Rational, & 36-Digit Fixed-Point Transcendental/Newton Oracle
BEGIN {
    BASE = 10000000
    LOGB = 7
    SCALE_DEC = 36
    fp_init_scale()
    if (MODE == "") MODE = "SELFTEST"
}

function bi_norm(A,    L) {
    L = A[0]
    while (L > 1 && A[L] == 0) { delete A[L]; L-- }
    A[0] = L
    if (L == 1 && A[1] == 0) A["sign"] = 1
}

function bi_from_str(s, A,    n, i, pos, chunk, sign) {
    delete A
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
    A[0] = i; A["sign"] = sign
    bi_norm(A)
}

function bi_copy(SRC, DST,    i) {
    delete DST
    DST[0] = SRC[0]; DST["sign"] = SRC["sign"]
    for (i = 1; i <= SRC[0]; i++) DST[i] = SRC[i]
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
        ai = (i <= A[0]) ? A[i] : 0
        bv = (i <= B[0]) ? B[i] : 0
        t = ai + bv + carry
        if (t >= BASE) { TMP[i] = t - BASE; carry = 1 }
        else { TMP[i] = t; carry = 0 }
    }
    if (carry > 0) { L++; TMP[L] = carry }
    delete C; C[0] = L; C["sign"] = 1
    for (i = 1; i <= L; i++) C[i] = TMP[i]
    bi_norm(C)
}

function bi_sub_abs(A, B, C,    L, i, borrow, t, bv, TMP) {
    L = A[0]; borrow = 0
    for (i = 1; i <= L; i++) {
        bv = (i <= B[0]) ? B[i] : 0
        t = A[i] - bv - borrow
        if (t < 0) { TMP[i] = t + BASE; borrow = 1 }
        else { TMP[i] = t; borrow = 0 }
    }
    delete C; C[0] = L; C["sign"] = 1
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

function bi_sub(A, B, C,    NB) {
    bi_copy(B, NB); NB["sign"] = -NB["sign"]
    bi_add(A, NB, C)
}

function bi_mul(A, B, C,    LA, LB, LC, i, j, carry, t, q, TMP) {
    if (bi_is_zero(A) || bi_is_zero(B)) { bi_from_str("0", C); return }
    LA = A[0]; LB = B[0]; LC = LA + LB
    for (i = 1; i <= LC; i++) TMP[i] = 0
    for (i = 1; i <= LA; i++) {
        carry = 0
        for (j = 1; j <= LB; j++) {
            # Lemma 5 exact invariant: t <= 10^14 - 1 < 2^53
            t = TMP[i + j - 1] + A[i] * B[j] + carry
            q = int(t / BASE)
            TMP[i + j - 1] = t - q * BASE
            carry = q
        }
        if (carry > 0) TMP[i + LB] += carry
    }
    delete C; C[0] = LC
    C["sign"] = (A["sign"] == B["sign"]) ? 1 : -1
    for (i = 1; i <= LC; i++) C[i] = TMP[i]
    bi_norm(C)
}

function bi_mul_small(A, m, C,    i, carry, t, q, TMP, sm) {
    if (m == 0 || bi_is_zero(A)) { bi_from_str("0", C); return }
    sm = (m < 0) ? -1 : 1
    if (m < 0) m = -m
    carry = 0
    for (i = 1; i <= A[0]; i++) {
        t = A[i] * m + carry
        q = int(t / BASE)
        TMP[i] = t - q * BASE
        carry = q
    }
    delete C; C[0] = A[0]
    for (i = 1; i <= A[0]; i++) C[i] = TMP[i]
    while (carry > 0) {
        C[0]++
        q = int(carry / BASE)
        C[C[0]] = carry - q * BASE
        carry = q
    }
    C["sign"] = (A["sign"] == sm) ? 1 : -1
    bi_norm(C)
}

function bi_divmod_abs(A, B, Q, R,    cmp, i, ch, d, lo, hi, mid, T1, T2, sA, lenS, qstr) {
    cmp = bi_cmp_abs(A, B)
    if (cmp < 0) { bi_from_str("0", Q); bi_copy(A, R); R["sign"] = 1; return }
    if (cmp == 0) { bi_from_str("1", Q); bi_from_str("0", R); return }
    sA = bi_to_str(A)
    if (substr(sA, 1, 1) == "-") sA = substr(sA, 2)
    lenS = length(sA)
    bi_from_str("0", R); qstr = ""
    for (i = 1; i <= lenS; i++) {
        ch = substr(sA, i, 1) + 0
        bi_mul_small(R, 10, T1)
        bi_from_str(ch "", T2)
        bi_add_abs(T1, T2, R)
        if (bi_cmp_abs(R, B) < 0) { qstr = qstr "0" }
        else {
            lo = 1; hi = 9; d = 1
            while (lo <= hi) {
                mid = int((lo + hi) / 2)
                bi_mul_small(B, mid, T1)
                if (bi_cmp_abs(T1, R) <= 0) { d = mid; lo = mid + 1 }
                else hi = mid - 1
            }
            qstr = qstr d
            bi_mul_small(B, d, T1)
            bi_sub_abs(R, T1, T2)
            bi_copy(T2, R)
        }
    }
    bi_from_str(qstr, Q)
}

function bi_gcd(A, B, G,    U, V, Q, R) {
    bi_copy(A, U); U["sign"] = 1
    bi_copy(B, V); V["sign"] = 1
    while (!bi_is_zero(V)) {
        bi_divmod_abs(U, V, Q, R)
        bi_copy(V, U); bi_copy(R, V)
    }
    bi_copy(U, G)
}

function rat_reduce(P, Q, PR, QR,    G, R1, R2, sgn) {
    if (bi_is_zero(P)) { bi_from_str("0", PR); bi_from_str("1", QR); return }
    sgn = (P["sign"] == Q["sign"]) ? 1 : -1
    bi_gcd(P, Q, G)
    bi_divmod_abs(P, G, PR, R1); PR["sign"] = sgn
    bi_divmod_abs(Q, G, QR, R2); QR["sign"] = 1
}

function rat_round_sci(P, Q, p,    sgn, U, V, QUO, REM, sQ, digits, exp10, T1, T2, d, lo, hi, mid, c2, cmp_half, last_d, carry, i, arr, out, esgn, eabs) {
    if (bi_is_zero(P)) {
        out = "0"
        if (p > 1) { out = out "."; for (i = 2; i <= p; i++) out = out "0" }
        return out "e+00"
    }
    sgn = (P["sign"] == Q["sign"]) ? "" : "-"
    bi_copy(P, U); U["sign"] = 1
    bi_copy(Q, V); V["sign"] = 1
    bi_divmod_abs(U, V, QUO, REM)
    digits = ""
    if (!bi_is_zero(QUO)) {
        sQ = bi_to_str(QUO)
        exp10 = length(sQ) - 1
        digits = sQ
    } else {
        exp10 = -1
        while (digits == "") {
            bi_mul_small(REM, 10, T1); bi_copy(T1, REM)
            if (bi_cmp_abs(REM, V) < 0) exp10--
            else {
                lo = 1; hi = 9; d = 1
                while (lo <= hi) {
                    mid = int((lo + hi) / 2)
                    bi_mul_small(V, mid, T1)
                    if (bi_cmp_abs(T1, REM) <= 0) { d = mid; lo = mid + 1 }
                    else hi = mid - 1
                }
                digits = d ""
                bi_mul_small(V, d, T1); bi_sub_abs(REM, T1, T2); bi_copy(T2, REM)
            }
        }
    }
    if (length(digits) > p) {
        bi_copy(V, T1)
        for (i = 1; i <= exp10 - p + 1; i++) { bi_mul_small(T1, 10, T2); bi_copy(T2, T1) }
        bi_divmod_abs(U, T1, QUO, REM)
        digits = bi_to_str(QUO)
        bi_copy(T1, V)
    } else {
        while (length(digits) < p) {
            bi_mul_small(REM, 10, T1); bi_copy(T1, REM)
            if (bi_cmp_abs(REM, V) < 0) digits = digits "0"
            else {
                lo = 1; hi = 9; d = 1
                while (lo <= hi) {
                    mid = int((lo + hi) / 2)
                    bi_mul_small(V, mid, T1)
                    if (bi_cmp_abs(T1, REM) <= 0) { d = mid; lo = mid + 1 }
                    else hi = mid - 1
                }
                digits = digits d
                bi_mul_small(V, d, T1); bi_sub_abs(REM, T1, T2); bi_copy(T2, REM)
            }
        }
    }
    bi_mul_small(REM, 2, c2)
    cmp_half = bi_cmp_abs(c2, V)
    last_d = substr(digits, p, 1) + 0
    carry = (cmp_half > 0 || (cmp_half == 0 && (last_d % 2 == 1))) ? 1 : 0
    for (i = p; i >= 1; i--) {
        arr[i] = substr(digits, i, 1) + 0 + carry
        if (arr[i] == 10) { arr[i] = 0; carry = 1 } else carry = 0
    }
    if (carry == 1) {
        exp10++; arr[1] = 1
        for (i = 2; i <= p; i++) arr[i] = 0
    }
    out = sgn arr[1]
    if (p > 1) { out = out "."; for (i = 2; i <= p; i++) out = out arr[i] }
    esgn = (exp10 < 0) ? "-" : "+"
    eabs = (exp10 < 0) ? -exp10 : exp10
    return out sprintf("e%s%02d", esgn, eabs)
}

# --- 36-Digit Fixed-Point Transcendental Engine (10^36 Scaling) ---
function fp_init_scale(    s, i) {
    s = "1"
    for (i = 1; i <= SCALE_DEC; i++) s = s "0"
    bi_from_str(s, FP_ONE)
    bi_from_str("693147180559945309417232121458176568", FP_LN2)
    bi_from_str("500000000000000000000000000000000000", FP_HALF)
}

function fp_mul(A, B, OUT,    T1, T2, Q, R) {
    bi_mul(A, B, T1)
    T1["sign"] = 1
    bi_add_abs(T1, FP_HALF, T2)
    bi_divmod_abs(T2, FP_ONE, Q, R)
    Q["sign"] = (A["sign"] == B["sign"]) ? 1 : -1
    bi_copy(Q, OUT)
    bi_norm(OUT)
}

function fp_div(A, B, OUT,    T1, Q, R) {
    bi_mul(A, FP_ONE, T1)
    T1["sign"] = 1
    bi_divmod_abs(T1, B, Q, R)
    Q["sign"] = (A["sign"] == B["sign"]) ? 1 : -1
    bi_copy(Q, OUT)
    bi_norm(OUT)
}

function fp_ln_ratio(A_in, B_in, OUT_FP,    U, V, k2, T1, T2, NUM, DEN, Y_FP, Y2_FP, TERM, KTERM, SUM_FP, k, R1, K2_TERM) {
    bi_copy(A_in, U); U["sign"] = 1
    bi_copy(B_in, V); V["sign"] = 1
    k2 = 0
    while (1) {
        bi_mul_small(U, 3, T1); bi_mul_small(V, 2, T2)
        if (bi_cmp_abs(T1, T2) < 0) { bi_mul_small(U, 2, T1); bi_copy(T1, U); k2-- }
        else break
    }
    while (1) {
        bi_mul_small(U, 3, T1); bi_mul_small(V, 4, T2)
        if (bi_cmp_abs(T1, T2) > 0) { bi_mul_small(V, 2, T1); bi_copy(T1, V); k2++ }
        else break
    }
    bi_sub(U, V, NUM); bi_add(U, V, DEN)
    if (bi_is_zero(NUM)) { bi_mul_small(FP_LN2, k2, OUT_FP); return }
    bi_mul(NUM, FP_ONE, T1); bi_divmod_abs(T1, DEN, Y_FP, R1); Y_FP["sign"] = NUM["sign"]
    fp_mul(Y_FP, Y_FP, Y2_FP)
    bi_copy(Y_FP, TERM); bi_copy(Y_FP, SUM_FP)
    for (k = 1; k <= 32; k++) {
        fp_mul(TERM, Y2_FP, T1); bi_copy(T1, TERM)
        bi_from_str((2 * k + 1) "", KTERM)
        bi_divmod_abs(TERM, KTERM, T2, R1); T2["sign"] = TERM["sign"]
        if (bi_is_zero(T2)) break
        bi_add(SUM_FP, T2, T1); bi_copy(T1, SUM_FP)
    }
    bi_mul_small(SUM_FP, 2, T1)
    bi_mul_small(FP_LN2, k2, K2_TERM)
    bi_add(T1, K2_TERM, OUT_FP)
}

function fp_exp_neg(X_FP, OUT_FP,    R_FP, m, THR, TWO_BI, T1, T2, TERM, SUM_FP, k, KD, REM, i) {
    if (bi_is_zero(X_FP)) { bi_copy(FP_ONE, OUT_FP); return }
    bi_copy(X_FP, R_FP); R_FP["sign"] = 1
    bi_from_str("50000000000000000000000000000000000", THR)
    m = 0
    bi_from_str("2", TWO_BI)
    while (bi_cmp_abs(R_FP, THR) > 0) {
        bi_divmod_abs(R_FP, TWO_BI, T1, REM)
        bi_copy(T1, R_FP)
        m++
    }
    bi_copy(FP_ONE, SUM_FP)
    bi_copy(FP_ONE, TERM)
    for (k = 1; k <= 30; k++) {
        fp_mul(TERM, R_FP, T1)
        T1["sign"] = -TERM["sign"]
        bi_from_str(k "", KD)
        bi_divmod_abs(T1, KD, T2, REM)
        T2["sign"] = T1["sign"]
        if (bi_is_zero(T2)) break
        bi_copy(T2, TERM)
        bi_add(SUM_FP, TERM, T1)
        bi_copy(T1, SUM_FP)
    }
    for (i = 1; i <= m; i++) {
        fp_mul(SUM_FP, SUM_FP, T1)
        bi_copy(T1, SUM_FP)
    }
    bi_copy(SUM_FP, OUT_FP)
}

function fp_from_dec_str(s, OUT_FP,    pos, ip, fp, pad, i) {
    gsub(/^[ \t]+|[ \t]+$/, "", s)
    pos = index(s, ".")
    if (pos == 0) { ip = s; fp = "" }
    else { ip = substr(s, 1, pos - 1); fp = substr(s, pos + 1) }
    if (length(fp) > SCALE_DEC) fp = substr(fp, 1, SCALE_DEC)
    pad = SCALE_DEC - length(fp)
    for (i = 1; i <= pad; i++) fp = fp "0"
    bi_from_str(ip fp, OUT_FP)
}

MODE == "RATIONAL_28" {
    rec_id = $1; dist_id = $2
    bi_from_str($3, P); bi_from_str($4, Q)
    rat_reduce(P, Q, PR, QR)
    printf("%s,%s,%s,%s,%s\n", rec_id, dist_id, bi_to_str(PR), bi_to_str(QR), rat_round_sci(PR, QR, 28))
}

MODE == "TFIDF_EXACT28" {
    rec_id = $1; dist_id = $2
    bi_from_str($3, PTF); bi_from_str($4, QTF)
    bi_from_str($5, NDOC); bi_from_str($6, DFDOC)
    fp_ln_ratio(NDOC, DFDOC, LN_FP)
    bi_mul(LN_FP, PTF, NUM_W)
    bi_mul(FP_ONE, QTF, DEN_W)
    printf("%s,%s,%s\n", rec_id, dist_id, rat_round_sci(NUM_W, DEN_W, 28))
}

MODE == "UMAP_SIGMA_DEFECT" {
    rec_id = $1; dist_id = $2
    fp_from_dec_str($3, SIG)
    bi_from_str($4, T_NUM); bi_from_str($5, T_DEN)
    fp_div(T_NUM, T_DEN, TARGET_FP)
    bi_from_str($6, BM)
    K_nb = $7 + 0
    delete D_STR
    for (j = 1; j <= K_nb; j++) {
        bi_from_str($(7 + j), DJ_INT)
        fp_div(DJ_INT, BM, TMP_DFP)
        D_STR[j] = bi_to_str(TMP_DFP)
    }
    for (it = 1; it <= 3; it++) {
        bi_from_str("0", F_SUM)
        bi_from_str("0", D_SUM)
        for (j = 1; j <= K_nb; j++) {
            bi_from_str(D_STR[j], DJ_FP)
            fp_div(DJ_FP, SIG, RATIO_FP)
            fp_exp_neg(RATIO_FP, E_FP)
            bi_add(F_SUM, E_FP, T1); bi_copy(T1, F_SUM)
            fp_mul(DJ_FP, E_FP, DE_FP)
            bi_add(D_SUM, DE_FP, T2); bi_copy(T2, D_SUM)
        }
        bi_sub(F_SUM, TARGET_FP, F_VAL)
        fp_mul(SIG, SIG, SIG2)
        fp_div(D_SUM, SIG2, FPR_VAL)
        if (bi_is_zero(FPR_VAL)) break
        fp_div(F_VAL, FPR_VAL, STEP_FP)
        bi_sub(SIG, STEP_FP, NEXT_SIG)
        bi_copy(NEXT_SIG, SIG)
    }
    printf("%s,%s,%s\n", rec_id, dist_id, rat_round_sci(SIG, FP_ONE, 28))
}

END {
    if (MODE == "SELFTEST") {
        bi_from_str("1633449471", P0); bi_from_str("1634874323", Q0)
        rat_reduce(P0, Q0, PR0, QR0)
        fp_from_dec_str("1.5", X15)
        fp_exp_neg(X15, E15)
        bi_from_str("48", A48); bi_from_str("2", B2)
        fp_ln_ratio(A48, B2, LN24)
        printf("LDA28=%s\nEXP_NEG15=%s\nLN24=%s\n",
               rat_round_sci(PR0, QR0, 28),
               rat_round_sci(E15, FP_ONE, 28),
               rat_round_sci(LN24, FP_ONE, 28))
    }
}
