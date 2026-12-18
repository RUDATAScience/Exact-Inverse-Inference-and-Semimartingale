# csv_schema_inspector.awk : Strictly POSIX-compliant CSV Column Profiler
function clear_map(M,    k) {
    for (k in M) delete M[k]
}

function parse_csv_line(line, fields,    n, i, len, c, in_q, tok) {
    clear_map(fields)
    sub(/\r$/, "", line)
    len = length(line)
    n = 0; in_q = 0; tok = ""
    for (i = 1; i <= len; i++) {
        c = substr(line, i, 1)
        if (in_q) {
            if (c == "\"") {
                if (i < len && substr(line, i + 1, 1) == "\"") {
                    tok = tok "\""; i++
                } else {
                    in_q = 0
                }
            } else {
                tok = tok c
            }
        } else {
            if (c == "\"") {
                in_q = 1
            } else if (c == ",") {
                n++; fields[n] = tok; tok = ""
            } else {
                tok = tok c
            }
        }
    }
    n++; fields[n] = tok
    return n
}

function is_num_str(s,    t) {
    t = s
    gsub(/^[ \t]+|[ \t]+$/, "", t)
    if (t == "" || t == "NA" || t == "NaN" || t == "nan" || t == "null" || t == "None") return 0
    return (t ~ /^[-+]?([0-9]+\.?[0-9]*|\.[0-9]+)([eE][-+]?[0-9]+)?$/)
}

function sig_digits_str(s,    t, p_e, mant) {
    t = s
    gsub(/^[ \t+-]+|[ \t]+$/, "", t)
    p_e = match(t, /[eE]/)
    mant = (p_e > 0) ? substr(t, 1, p_e - 1) : t
    gsub(/\./, "", mant)
    sub(/^0+/, "", mant)
    return length(mant)
}

NR == 1 {
    ncol = parse_csv_line($0, hdr)
    for (j = 1; j <= ncol; j++) {
        gsub(/^[ \t]+|[ \t]+$/, "", hdr[j])
        if (hdr[j] == "") hdr[j] = "col_" j
        cnt_all[j] = 0; cnt_num[j] = 0; cnt_miss[j] = 0
        sum1[j] = 0.0; sum2[j] = 0.0; sum3[j] = 0.0
        sum_dig[j] = 0
    }
    next
}

{
    if ($0 ~ /^[ \t\r]*$/) next
    nf = parse_csv_line($0, row)
    for (j = 1; j <= ncol; j++) {
        val_s = (j <= nf) ? row[j] : ""
        cnt_all[j]++
        t_trim = val_s
        gsub(/^[ \t]+|[ \t]+$/, "", t_trim)
        if (t_trim == "" || t_trim == "NA" || t_trim == "NaN" || t_trim == "nan" || t_trim == "null" || t_trim == "None") {
            cnt_miss[j]++
        } else if (is_num_str(t_trim)) {
            v = t_trim + 0.0
            n_curr = ++cnt_num[j]
            if (n_curr == 1 || v < min_v[j]) min_v[j] = v
            if (n_curr == 1 || v > max_v[j]) max_v[j] = v
            sum1[j] += v
            sum2[j] += v * v
            sum3[j] += v * v * v
            sum_dig[j] += sig_digits_str(t_trim)
        }
    }
}

END {
    printf("col_idx,col_name,total_rows,numeric_rows,missing_rows,is_auditable,mean,std,skewness,min,max,avg_str_digits\n")
    for (j = 1; j <= ncol; j++) {
        n = cnt_num[j]
        aud = (n >= 4) ? 1 : 0
        if (n > 0) {
            mu = sum1[j] / n
            var_v = (n > 1) ? (sum2[j] - n * mu * mu) / (n - 1) : 0.0
            if (var_v < 0.0) var_v = 0.0
            sd = sqrt(var_v)
            if (n > 2 && sd > 1e-15) {
                m3 = (sum3[j] - 3.0 * mu * sum2[j] + 2.0 * n * mu * mu * mu) / n
                sk = m3 / (sd * sd * sd)
            } else {
                sk = 0.0
            }
            avg_d = sum_dig[j] / n
            printf("%d,%s,%d,%d,%d,%d,%.8g,%.8g,%.6f,%.8g,%.8g,%.2f\n",
                   j, hdr[j], cnt_all[j], n, cnt_miss[j], aud, mu, sd, sk, min_v[j], max_v[j], avg_d)
        } else {
            printf("%d,%s,%d,%d,%d,0,NaN,NaN,NaN,NaN,NaN,0.00\n",
                   j, hdr[j], cnt_all[j], n, cnt_miss[j])
        }
    }
}
