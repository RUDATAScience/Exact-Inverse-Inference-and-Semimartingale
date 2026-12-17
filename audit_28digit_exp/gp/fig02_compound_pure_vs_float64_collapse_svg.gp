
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

set terminal svg size 1320,792 enhanced font "Sans,11"
set output "audit_28digit_exp/plots/fig02_compound_pure_vs_float64_collapse.svg"
set title "Theorem 1(3): Large-Denominator Rational Recovery (Q > 2^{26}) — Pure Exact CF vs Python float64 Collapse" font ",13"
set xlabel "Retained Significant Decimal Digits p"
set ylabel "Exact 28-Digit Recovery Rate (%)"
set xrange [2:28]
set yrange [-3:105]
set xtics 2,2,28
set key left top box opaque font ",10"

set arrow 1 from 15.955,-3 to 15.955,105 nohead lc rgb "#C0392B" lw 1.8 dt 2
set label 1 "Python float64 Information Barrier\n(Q > 2^{26} = 6.71x10^7 Unidentifiable)" at 6.0,62 font ",10" tc rgb "#C0392B"

plot "audit_28digit_exp/csv/02_phase_transition_compound_vs_float64.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse (Pure CF)", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym (Pure CF)", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkewKurt (Pure CF)", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym (Pure CF)", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkewKurt (Pure CF)", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal (Pure CF)", \
     "" every ::1 using 1:15 with linespoints lc rgb "#E74C3C" lw 3.0 dt 3 pt 6 ps 1.3 title "6-Dist Mean via Python float64 (Collapsed)"
