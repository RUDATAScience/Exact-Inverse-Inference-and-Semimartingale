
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
set output "solution_S1_S4_exp/plots/sfig01_S1_dirty_pipeline_tube_cf.svg"
set multiplot layout 1,2 title "Solution S1: Semimartingale-Tube Early-Stopping CF on Forward-Contaminated float64 Outputs" font ",14"

set title "(A) Recovery Across Cancellation Shifts B_{shift} (Solid: Tube-CF, Dashed: Naive CF)"
set logscale x 10
set format x "10^{%L}"
set xlabel "Baseline Cancellation Shift B_{shift} (Condition Degradation)"
set ylabel "Exact 28-Digit Recovery Rate (%)"
set xrange [8:250000]
set yrange [-4:106]
set key bottom left box opaque font ",9"

plot "solution_S1_S4_exp/csv/01c_S1_dirty_pipeline_wide.csv" every ::1 using 1:8  with linespoints ls 1 title "D1: Binom-Sparse (Tube-CF)", \
     "" every ::1 using 1:2  with lines lc rgb "#D92B2B" lw 1.6 dt 3 title "D1: Naive CF", \
     "" every ::1 using 1:10 with linespoints ls 3 title "D3: HighSkewKurt (Tube-CF)", \
     "" every ::1 using 1:4  with lines lc rgb "#E67E22" lw 1.6 dt 3 title "D3: Naive CF", \
     "" every ::1 using 1:13 with linespoints ls 6 title "D6: Normal (Tube-CF)", \
     "" every ::1 using 1:7  with lines lc rgb "#2C3E50" lw 1.6 dt 3 title "D6: Naive CF", \
     "" every ::1 using 1:22 with linespoints ls 7 title "6-Dist Mean (Dual-Probe CF)"

unset logscale x
unset format x
set title "(B) 6-Distribution Comparison at B_{shift} = 20,000 (~4.3 Digits Lost)"
set xrange [0.35:6.65]
set yrange [0:112]
set xlabel "Probability Distribution Family"
set ylabel "Exact 28-Digit Recovery / False-Lock Rate (%)"
set xtics rotate by -15 font ",10"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.19
set key top right box opaque font ",9"

plot "solution_S1_S4_exp/csv/01b_S1_dist_comparison_shift2e4.csv" every ::1 using ($1-0.285):8:xtic(3)  with boxes lc rgb "#95A5A6" title "Naive CF Recovery", \
     "" every ::1 using ($1-0.095):10 with boxes lc rgb "#E74C3C" title "Naive CF False-Lock", \
     "" every ::1 using ($1+0.095):11 with boxes lc rgb "#27AE60" title "S1 Tube-Theory CF", \
     "" every ::1 using ($1+0.285):13 with boxes lc rgb "#2980B9" title "S1 Tube-DualProbe CF"

unset multiplot
