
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

set terminal svg size 1632,756 enhanced font "Sans,11"
set output "solution_S1_S4_exp/plots/sfig04_S3_transcendental_tfidf_and_umap_newton.svg"
set multiplot layout 1,2 title "Solution S3: Hybrid 28-Digit Recovery for Transcendental TF-IDF and Implicit UMAP Bandwidths" font ",13"

set title "(A) Compositional TF-IDF: Quotient-CF Log Sieve vs Naive Rational CF"
set xlabel "Retained Significant Decimal Digits p"
set ylabel "Exact 28-Digit Transcendental Recovery Rate (%)"
set xrange [6:20]
set yrange [-4:106]
set xtics 6,2,20
set arrow 3 from 15.955,-4 to 15.955,106 nohead lc rgb "#7F8C8D" lw 1.5 dt 2
set key center right box opaque font ",9"

plot "solution_S1_S4_exp/csv/04c_S3_tfidf_sieve_wide.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse (Log Sieve)", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym (Log Sieve)", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkewKurt (Log Sieve)", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym (Log Sieve)", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkewKurt (Log Sieve)", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal (Log Sieve)", \
     "" every ::1 using 1:8 with linespoints ls 8 title "Naive Rational CF (All Dists ~ 0%)"
unset arrow 3

set title "(B) Implicit UMAP Bandwidth: 36-Digit Defect-Correction Newton Steps"
set xlabel "Initial Guess Precision p_{init} (Digits: 4=Coarse, 8=float32, 16=float64)"
set ylabel "Exact 28-Digit Convergence Rate (%)"
set xrange [3:16.5]
set yrange [-4:106]
set xtics (3, 4, 6, 8, 12, 16)
set key bottom right box opaque font ",9"

plot "solution_S1_S4_exp/csv/04d_S3_umap_defect_wide.csv" every ::1 using 1:20 with linespoints ls 8 title "0-Step Raw Initial Guess (0%)", \
     "" every ::1 using 1:21 with linespoints ls 2 title "1-Step Defect Newton (6-Dist Mean)", \
     "" every ::1 using 1:22 with linespoints ls 5 title "2-Step Defect Newton (6-Dist Mean)", \
     "" every ::1 using 1:23 with linespoints ls 1 title "3-Step Defect Newton (POSIX awk Oracle)"

unset multiplot
