# Pure POSIX awk Base-10^7 BigInt & Exact 28-Digit Rational Oracle
BEGIN {
    BASE = 10000000
    LOGB = 7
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
            # Lemma 5 bound: t <= 10^14 - 1 < 2^53, q < 10^7 << 2^53 / 10^7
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

MODE == "RATIONAL_SWEEP" {
    # Input: rec_id dist_id P_str Q_str
    rec_id = $1; dist_id = $2
    bi_from_str($3, P); bi_from_str($4, Q)
    rat_reduce(P, Q, PR, QR)
    line = rec_id "," dist_id "," bi_to_str(PR) "," bi_to_str(QR) "," rat_round_sci(PR, QR, 28)
    for (p = 2; p <= 28; p++) line = line "," rat_round_sci(PR, QR, p)
    print line
}

MODE == "SAMPLE_MOMENTS" {
    # Input: rec_id dist_id scale_M n k_1 k_2 ... k_n
    rec_id = $1; dist_id = $2
    bi_from_str($3, BM); n = $4 + 0
    bi_from_str("0", S1); bi_from_str("0", S2)
    for (i = 1; i <= n; i++) {
        bi_from_str($(4 + i), X)
        if (i == 1) bi_copy(X, X1)
        bi_add(S1, X, T1); bi_copy(T1, S1)
        bi_mul(X, X, X2)
        bi_add(S2, X2, T2); bi_copy(T2, S2)
    }
    rat_reduce(S1, BM, SUM_P, SUM_Q)
    bi_mul_small(S2, n, NS2)
    bi_mul(S1, S1, S1SQ)
    bi_sub(NS2, S1SQ, VAR_NUM)
    bi_mul(BM, BM, BMSQ)
    bi_mul_small(BMSQ, n * (n - 1), VAR_DEN)
    rat_reduce(VAR_NUM, VAR_DEN, VP, VQ)

    bi_mul_small(X1, n, NX1)
    bi_sub(NX1, S1, DIFF1)
    bi_mul(DIFF1, DIFF1, DIFF1SQ)
    bi_mul_small(DIFF1SQ, n - 1, ZSQ_NUM)
    bi_mul_small(VAR_NUM, n, ZSQ_DEN)
    if (bi_is_zero(ZSQ_DEN)) { bi_from_str("0", ZP); bi_from_str("1", ZQ) }
    else { rat_reduce(ZSQ_NUM, ZSQ_DEN, ZP, ZQ) }

    printf("%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n",
        rec_id, dist_id,
        bi_to_str(SUM_P), bi_to_str(SUM_Q), rat_round_sci(SUM_P, SUM_Q, 28),
        bi_to_str(VP), bi_to_str(VQ), rat_round_sci(VP, VQ, 28),
        bi_to_str(ZP), bi_to_str(ZQ))
}

END {
    if (MODE == "SELFTEST") {
        bi_from_str("1633449471", P); bi_from_str("1634874323", Q)
        rat_reduce(P, Q, PR, QR)
        s28 = rat_round_sci(PR, QR, 28)
        s16 = rat_round_sci(PR, QR, 16)
        bi_from_str("9999999", L1); bi_mul(L1, L1, L2)
        printf("POSIX_AWK_ORACLE_OK | LDA_28=%s | LDA_16=%s | MAX_LIMB_SQ=%s\n",
               s28, s16, bi_to_str(L2))
    }
}
