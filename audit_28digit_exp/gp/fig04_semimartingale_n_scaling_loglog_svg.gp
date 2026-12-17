
set datafile separator ","
set grid back lc rgb "#D8DEE9" lw 0.9 dt 3
set border lw 1.2 lc rgb "#2E3440"

set style line 1 lc rgb "#D92B2B" lw 2.4 pt 7  ps 1.15   # D1: Binomial (Sparse Minority)
set style line 2 lc rgb "#1F77B4" lw 2.0 pt 5  ps 1.05   # D2: Binomial (Symmetric)
set style line 3 lc rgb "#E67E22" lw 2.0 pt 9  ps 1.15   # D3: High-Skew & High-Kurtosis
set style line 4 lc rgb "#8E44AD" lw 2.0 pt 11 ps 1.15   # D4: High-Kurtosis Symmetric
set style line 5 lc rgb "#16A085" lw 2.0 pt 13 ps 1.15   # D5: Low-Skew & Low-Kurtosis
set style line 6 lc rgb "#2C3E50" lw 2.2 pt 4  ps 1.05   # D6: Normal Distribution
set style line 7 lc rgb "#111111" lw 2.2 dt 2            # Theoretical Reference 1
set style line 8 lc rgb "#C0392B" lw 2.2 dt 4            # Theoretical Reference 2

set terminal svg size 1320,816 enhanced font "Sans,11"
set output "audit_28digit_exp/plots/fig04_semimartingale_n_scaling_loglog.svg"
set title "Theorem 2 & Lemma 3: Semimartingale Rounding Error Scaling — O(sqrt(n) u) Diffusion vs O(n u) Drift" font ",13"
set logscale xy 10
set xlabel "Summation Operation Count n (Log Scale)"
set ylabel "Normalized Relative RMSE / u (Log Scale)"
set xrange [14:2300]
set key top left box opaque font ",10"

plot "audit_28digit_exp/csv/06b_exp2_n_scaling_rmse_wide.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse (Linear Drift O(n u))", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym (Martingale O(sqrt(n) u))", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkew+HighKurt", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkew+LowKurt", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal", \
     "" every ::1 using 1:8 with lines ls 7 title "Reference Slope alpha = 0.5 (sqrt(n))", \
     "" every ::1 using 1:9 with lines ls 8 title "Reference Slope alpha = 1.0 (Linear n)"
