# csv_column_extractor.awk : Pure POSIX awk Lossless Multi-Column String Extractor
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

function clean_tok(s,    t) {
    t = s
    gsub(/^[ \t]+|[ \t]+$/, "", t)
    gsub(/\t/, " ", t)
    return t
}

BEGIN {
    n_sel = split(COLS, sel_arr, ",")
    id_idx = (ID_COL != "") ? (ID_COL + 0) : 0
}

NR == 1 {
    nf = parse_csv_line($0, hdr)
    printf("row_idx\trow_label")
    for (k = 1; k <= n_sel; k++) {
        c_i = sel_arr[k] + 0
        cname = (c_i >= 1 && c_i <= nf) ? clean_tok(hdr[c_i]) : ("col_" c_i)
        if (cname == "") cname = "col_" c_i
        printf("\t%s", cname)
    }
    printf("\n")
    data_row = 0
    next
}

{
    if ($0 ~ /^[ \t\r]*$/) next
    nf = parse_csv_line($0, row)
    data_row++
    rlab = (id_idx >= 1 && id_idx <= nf) ? clean_tok(row[id_idx]) : sprintf("ROW_%04d", data_row)
    if (rlab == "") rlab = sprintf("ROW_%04d", data_row)
    printf("%d\t%s", data_row, rlab)
    for (k = 1; k <= n_sel; k++) {
        c_i = sel_arr[k] + 0
        v_s = (c_i >= 1 && c_i <= nf) ? clean_tok(row[c_i]) : ""
        printf("\t%s", v_s)
    }
    printf("\n")
}
