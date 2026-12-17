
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
set output "solution_S1_S4_exp/plots/sfig06_S4_multiscale_100_to_1M_stability.svg"
set multiplot layout 1,2 title "Solution S4 Multi-Scale Stability Across 10^2 to 10^6 Trials (D1 Sparse Binomial vs D3 Heavy-Tailed)" font ",13"

set logscale x 10
set format x "10^{%L}"
set xrange [80:1300000]
set yrange [-4:108]
set xlabel "Monte Carlo Trial Count N_{trials} (10^2 to 10^6)"

set title "(A) D1 Binom-Sparse: Forward Collapse Rate Across 10^2..10^6 Trials"
set ylabel "Topology Collapse Rate P(tau <= 128 | gamma=8) (%)"
set key center right box opaque font ",9"
plot "solution_S1_S4_exp/csv/05d_S4_multiscale_selected_wide.csv" every ::1 using 1:2  with linespoints ls 1 title "F1: Naive float32", \
     "" every ::1 using 1:8  with linespoints ls 3 title "F4: Stochastic Rounding", \
     "" every ::1 using 1:6  with linespoints ls 2 title "F3: TwoSum (f32 Input)", \
     "" every ::1 using 1:10 with linespoints ls 5 title "F5: Split-Input TwoSum (0%)"

set title "(B) D3 HighSkewKurt: 28-Digit Inverse Recovery Across 10^2..10^6 Trials"
set ylabel "Exact 28-Digit Inverse Recovery Rate (%)"
set key center right box opaque font ",9"
plot "solution_S1_S4_exp/csv/05d_S4_multiscale_selected_wide.csv" every ::1 using 1:23 with linespoints ls 5 title "F5: Split-Input TwoSum (~100%)", \
     "" every ::1 using 1:19 with linespoints ls 2 title "F3: TwoSum (f32 In: Drift Fails)", \
     "" every ::1 using 1:21 with linespoints ls 3 title "F4: Stochastic SR (Noise Fails)", \
     "" every ::1 using 1:15 with linespoints ls 1 title "F1: Naive float32"

unset multiplot
