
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

set terminal svg size 1620,744 enhanced font "Sans,11"
set output "audit_28digit_exp/plots/fig06_stopping_time_topology_collapse.svg"
set multiplot layout 1,2 title "Theorem 3: First-Passage Topology Collapse Probability P(tau <= n) & Multi-Scale Convergence" font ",14"

set title "(A) Collapse Probability vs Margin gamma (Solid: 1M Emp, Dashed: Ville UB)"
set xlabel "Normalized Separation Margin gamma = Delta_{min} / (n * mu_X * u)"
set ylabel "First-Passage Collapse Probability P(tau <= n) (%)"
set xrange [1:20]
set yrange [-3:105]
set key top right box opaque font ",9"

plot "audit_28digit_exp/csv/08b_exp3_stopping_prob_wide.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse (Emp)", \
     "" every ::1 using 1:8 with lines lc rgb "#D92B2B" lw 1.8 dt 2 title "D1: Ville-Bennett UB", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym (Emp)", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkewKurt (Emp)", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym (Emp)", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkewKurt (Emp)", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal (Emp)", \
     "" every ::1 using 1:13 with lines lc rgb "#2C3E50" lw 1.8 dt 2 title "D6: Ville-Bennett UB"

set title "(B) Stopping-Time Collapse Rate Across 10^2..10^6 Trials (gamma = 8.0)"
set logscale x 10
set format x "10^{%L}"
set xrange [80:1250000]
set yrange [-3:105]
set xlabel "Monte Carlo Trial Count N_{trials} (10^2 to 10^6)"
set ylabel "Collapse Rate P(tau <= n | gamma=8) (%)"
set key right center box opaque font ",9"

plot "audit_28digit_exp/csv/09b_exp3_stopping_multiscale_wide.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkewKurt", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkewKurt", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal"

unset multiplot
