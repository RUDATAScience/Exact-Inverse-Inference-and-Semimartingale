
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
set output "solution_S1_S4_exp/plots/sfig03_S2_vector_lll_breaking_float64_barrier.svg"
set multiplot layout 1,2 title "Solution S2: Exact Integer LLL Simultaneous Approximation Breaking the Scalar float64 Barrier (Q > 2^{26})" font ",13"

set title "(A) Exact 28-Digit Recovery from Standard Python float64 Only (Q ~ 10^{10}..10^{13})"
set xlabel "Coupled Common-Denominator Vector Dimension K"
set ylabel "Exact 28-Digit Recovery Rate from float64 (%)"
set xrange [0.5:12.5]
set yrange [-4:106]
set xtics (1, 2, 4, 8, 12)
set key bottom right box opaque font ",9"

plot "solution_S1_S4_exp/csv/03d_S2_K_axis_float64_wide.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse (Q ~ 2x10^{10})", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym (Q ~ 3.5x10^{10})", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkewKurt (Q ~ 1.6x10^{13})", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym (Q ~ 1.5x10^{13})", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkewKurt (Q ~ 9.7x10^{12})", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal (Q ~ 1.3x10^{13})"

set xtics autofreq
set title "(B) Digit Compression Law p_{vec}^*(K) on Heavy-Tailed D3 (Q ~ 1.6x10^{13})"
set xlabel "Retained Significant Decimal Digits p"
set ylabel "Exact 28-Digit Vector Recovery Rate (%)"
set xrange [8:28]
set yrange [-4:106]
set xtics 8,2,28
set arrow 2 from 15.955,-4 to 15.955,106 nohead lc rgb "#C0392B" lw 1.7 dt 2
set label 2 "IEEE 754 float64\n(p = 15.95)" at 16.2,32 font ",9" tc rgb "#C0392B"
set key top left box opaque font ",9"

plot "solution_S1_S4_exp/csv/03e_S2_p_sweep_by_K_wide.csv" every ::1 using 1:10 with linespoints ls 8 title "D3 Scalar CF (K = 1)", \
     "" every ::1 using 1:11 with linespoints ls 4 title "D3 Vector LLL (K = 2)", \
     "" every ::1 using 1:12 with linespoints ls 2 title "D3 Vector LLL (K = 4)", \
     "" every ::1 using 1:13 with linespoints ls 5 title "D3 Vector LLL (K = 8)"
unset arrow 2
unset label 2

unset multiplot
