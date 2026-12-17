
set datafile separator ","
set grid back lc rgb "#D8DEE9" lw 0.9 dt 3
set border lw 1.2 lc rgb "#2E3440"

set style line 1 lc rgb "#D92B2B" lw 2.3 pt 7  ps 1.15   # D1: Binom-Sparse
set style line 2 lc rgb "#1F77B4" lw 2.0 pt 5  ps 1.05   # D2: Binom-Sym
set style line 3 lc rgb "#E67E22" lw 2.1 pt 9  ps 1.15   # D3: HighSkewKurt
set style line 4 lc rgb "#8E44AD" lw 2.0 pt 11 ps 1.15   # D4: HighKurt-Sym
set style line 5 lc rgb "#16A085" lw 2.0 pt 13 ps 1.15   # D5: LowSkewKurt
set style line 6 lc rgb "#2C3E50" lw 2.2 pt 4  ps 1.05   # D6: Normal
set style line 7 lc rgb "#111111" lw 2.4 dt 2  pt 6 ps 1.1
set style line 8 lc rgb "#C0392B" lw 2.4 dt 3  pt 2 ps 1.1

set terminal svg size 1752,1128 enhanced font "Sans,11"
set output "solution_S1_S4_exp/plots/sfig07_master_S1_S4_6dist_dashboard.svg"
set multiplot layout 2,2 title "Master Synthesis Across 6 Distributions: Before vs After Solutions S1, S2, S3, and S4" font ",14"

set xrange [0.35:6.65]
set yrange [0:115]
set xtics rotate by -15 font ",10"
set style fill solid 0.85 border lc rgb "#222222"

set title "(A) S1 (1M Trials): Dirty Pipeline Recovery — Naive CF vs Tube-CF"
set ylabel "Exact 28-Digit Recovery Rate (%)"
set boxwidth 0.22
set key top right box opaque font ",8"
plot "solution_S1_S4_exp/csv/06_master_S1_S4_6dist_synthesis.csv" every ::1 using ($1-0.23):6:xtic(3) with boxes lc rgb "#95A5A6" title "Before: Naive CF", \
     "" every ::1 using ($1+0.00):7 with boxes lc rgb "#27AE60" title "After: S1 Tube-Theory CF", \
     "" every ::1 using ($1+0.23):8 with boxes lc rgb "#2980B9" title "After: S1 Tube-DualProbe CF"

set title "(B) S2 (Q > 2^{26}): float64 Recovery — Scalar CF (K=1) vs Exact LLL (K=4, 8)"
set ylabel "Exact 28-Digit Recovery from float64 (%)"
set boxwidth 0.22
set key center right box opaque font ",8"
plot "solution_S1_S4_exp/csv/06_master_S1_S4_6dist_synthesis.csv" every ::1 using ($1-0.23):9:xtic(3)  with boxes lc rgb "#C0392B" title "Before: Scalar CF (K=1)", \
     "" every ::1 using ($1+0.00):10 with boxes lc rgb "#2980B9" title "After: Exact LLL (K=4)", \
     "" every ::1 using ($1+0.23):11 with boxes lc rgb "#16A085" title "After: Exact LLL (K=8)"

set title "(C) S3: Transcendental TF-IDF (p=16) and UMAP (2-Step Newton from p=8)"
set ylabel "Exact 28-Digit Transcendental Recovery (%)"
set boxwidth 0.22
set key center right box opaque font ",8"
plot "solution_S1_S4_exp/csv/06_master_S1_S4_6dist_synthesis.csv" every ::1 using ($1-0.23):12:xtic(3) with boxes lc rgb "#95A5A6" title "Before: Naive Rational CF", \
     "" every ::1 using ($1+0.00):13 with boxes lc rgb "#8E44AD" title "After: S3 TF-IDF Log Sieve", \
     "" every ::1 using ($1+0.23):14 with boxes lc rgb "#E67E22" title "After: S3 UMAP 2-Step Newton"

set title "(D) S4 (1M Trials): 28-Digit Inverse Recovery — TwoSum(In32) vs SR vs Split-TwoSum"
set ylabel "Exact 28-Digit Recovery After 128-Step Sum (%)"
set boxwidth 0.22
set key center right box opaque font ",8"
plot "solution_S1_S4_exp/csv/06_master_S1_S4_6dist_synthesis.csv" every ::1 using ($1-0.23):17:xtic(3) with boxes lc rgb "#2980B9" title "TwoSum (f32 Input Drift)", \
     "" every ::1 using ($1+0.00):18 with boxes lc rgb "#E67E22" title "Stochastic Rounding (Noise)", \
     "" every ::1 using ($1+0.23):19 with boxes lc rgb "#27AE60" title "After: S4 Split-Input TwoSum"

unset multiplot
