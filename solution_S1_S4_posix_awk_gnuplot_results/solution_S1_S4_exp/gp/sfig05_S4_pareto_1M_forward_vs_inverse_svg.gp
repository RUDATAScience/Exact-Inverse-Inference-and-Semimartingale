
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

set terminal svg size 1632,780 enhanced font "Sans,11"
set output "solution_S1_S4_exp/plots/sfig05_S4_pareto_1M_forward_vs_inverse.svg"
set multiplot layout 1,2 title "Solution S4 (1,000,000 Trials/Dist): Eliminating Input Radix Drift and Stochastic-Rounding Trade-offs" font ",13"

set xrange [0.35:6.65]
set xtics rotate by -15 font ",10"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.14

set title "(A) Forward First-Passage Topology Collapse P(tau <= 128 | gamma=8) (%)"
set ylabel "Forward Topology Collapse Rate (%) [Lower is Better]"
set yrange [0:75]
set key top right box opaque font ",8"
plot "solution_S1_S4_exp/csv/05c_S4_pareto_1M_wide.csv" every ::1 using ($1-0.28):6:xtic(3)  with boxes lc rgb "#D92B2B" title "F1: Naive float32", \
     "" every ::1 using ($1-0.14):10 with boxes lc rgb "#7F8C8D" title "F2: Kahan (f32 In)", \
     "" every ::1 using ($1+0.00):14 with boxes lc rgb "#2980B9" title "F3: TwoSum (f32 In)", \
     "" every ::1 using ($1+0.14):18 with boxes lc rgb "#E67E22" title "F4: Stochastic SR", \
     "" every ::1 using ($1+0.28):22 with boxes lc rgb "#27AE60" title "F5: Split-Input TwoSum"

set title "(B) Exact 28-Digit Inverse Recovery Rate from Terminal Mean (%)"
set ylabel "Exact 28-Digit Inverse Recovery Rate (%) [Higher is Better]"
set yrange [0:115]
set key center right box opaque font ",8"
plot "solution_S1_S4_exp/csv/05c_S4_pareto_1M_wide.csv" every ::1 using ($1-0.28):7:xtic(3)  with boxes lc rgb "#D92B2B" title "F1: Naive float32", \
     "" every ::1 using ($1-0.14):11 with boxes lc rgb "#7F8C8D" title "F2: Kahan (f32 In)", \
     "" every ::1 using ($1+0.00):15 with boxes lc rgb "#2980B9" title "F3: TwoSum (f32 In)", \
     "" every ::1 using ($1+0.14):19 with boxes lc rgb "#E67E22" title "F4: Stochastic SR", \
     "" every ::1 using ($1+0.28):23 with boxes lc rgb "#27AE60" title "F5: Split-Input TwoSum"

unset multiplot
