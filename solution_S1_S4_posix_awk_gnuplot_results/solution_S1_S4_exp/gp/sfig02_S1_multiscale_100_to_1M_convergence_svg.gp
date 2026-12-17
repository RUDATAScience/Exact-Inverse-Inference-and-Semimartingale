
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

set terminal svg size 1776,660 enhanced font "Sans,11"
set output "solution_S1_S4_exp/plots/sfig02_S1_multiscale_100_to_1M_convergence.svg"
set multiplot layout 1,3 title "Solution S1 Multi-Scale Audit (100 to 1,000,000 Trials/Dist, B_{shift} = 10,000)" font ",14"

set logscale x 10
set format x "10^{%L}"
set xrange [80:1300000]
set xlabel "Monte Carlo Trial Count N_{trials} (10^2 to 10^6)"

set title "(A) 28-Digit Recovery Convergence (Tube vs Naive)"
set ylabel "Exact 28-Digit Recovery Rate (%)"
set yrange [-4:106]
set key center right box opaque font ",8"
plot "solution_S1_S4_exp/csv/02b_S1_multiscale_recovery_wide.csv" every ::1 using 1:8  with linespoints ls 1 title "D1 Tube-CF", \
     "" every ::1 using 1:10 with linespoints ls 3 title "D3 Tube-CF", \
     "" every ::1 using 1:13 with linespoints ls 6 title "D6 Tube-CF", \
     "" every ::1 using 1:2  with lines lc rgb "#D92B2B" lw 1.7 dt 3 title "D1 Naive CF", \
     "" every ::1 using 1:4  with lines lc rgb "#E67E22" lw 1.7 dt 3 title "D3 Naive CF", \
     "" every ::1 using 1:7  with lines lc rgb "#2C3E50" lw 1.7 dt 3 title "D6 Naive CF"

set title "(B) Spurious Overfitting False-Lock Rate (%)"
set ylabel "False-Lock Rate (q_hat > q_{true}) (%)"
set yrange [-4:106]
set key center right box opaque font ",8"
plot "solution_S1_S4_exp/csv/02c_S1_multiscale_falselock_wide.csv" every ::1 using 1:2  with linespoints lc rgb "#D92B2B" lw 1.9 dt 3 pt 7 title "D1 Naive False-Lock", \
     "" every ::1 using 1:4  with linespoints lc rgb "#E67E22" lw 1.9 dt 3 pt 9 title "D3 Naive False-Lock", \
     "" every ::1 using 1:7  with linespoints lc rgb "#2C3E50" lw 1.9 dt 3 pt 4 title "D6 Naive False-Lock", \
     "" every ::1 using 1:8  with lines ls 1 title "D1 Tube False-Lock (~0%)", \
     "" every ::1 using 1:10 with lines ls 3 title "D3 Tube False-Lock (~0%)", \
     "" every ::1 using 1:13 with lines ls 6 title "D6 Tube False-Lock (~0%)"

set title "(C) Simulation Precision MCSE Decay (10^2 to 10^6)"
set logscale y 10
set yrange [0.0005:10]
set ylabel "MCSE of Tube-CF Recovery (%)"
set key top right box opaque font ",8"
set arrow 1 from 80,0.10 to 1300000,0.10 nohead lc rgb "#C0392B" lw 1.6 dt 2
plot "solution_S1_S4_exp/csv/02d_S1_multiscale_mcse_wide.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkewKurt", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkewKurt", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal"
unset arrow 1
unset logscale y

unset multiplot
