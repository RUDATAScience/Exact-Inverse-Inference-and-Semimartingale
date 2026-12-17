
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
set output "audit_28digit_exp/plots/fig01_phase_transition_rational_algebraic.svg"
set multiplot layout 1,2 title "Theorem 1 & Lemma 1-2: Exact 28-Digit Inverse Reconstruction Phase Transition Across 6 Distributions" font ",14"

set xlabel "Retained Significant Decimal Digits p"
set ylabel "Exact 28-Digit Recovery Rate (%)"
set xrange [2:28]
set yrange [-3:105]
set xtics 2,2,28
set key bottom right box opaque font ",10"

set arrow 1 from 15.955,-3 to 15.955,105 nohead lc rgb "#7F8C8D" lw 1.6 dt 2
set label 1 "IEEE754 binary64\n(p=15.95)" at 16.2,28 font ",9" tc rgb "#555555"

set title "(A) Rational Unbiased Sample Variance S^2 (Truncated CF)"
plot "audit_28digit_exp/csv/01_phase_transition_rational_var.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkew+HighKurt", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkew+LowKurt", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal"

set title "(B) Quadratic Algebraic Standardized Score Z_1 = sgn*sqrt(P/Q)"
plot "audit_28digit_exp/csv/03_phase_transition_algebraic_z.csv" every ::1 using 1:2 with linespoints ls 1 title "D1: Binom-Sparse", \
     "" every ::1 using 1:3 with linespoints ls 2 title "D2: Binom-Sym", \
     "" every ::1 using 1:4 with linespoints ls 3 title "D3: HighSkew+HighKurt", \
     "" every ::1 using 1:5 with linespoints ls 4 title "D4: HighKurt-Sym", \
     "" every ::1 using 1:6 with linespoints ls 5 title "D5: LowSkew+LowKurt", \
     "" every ::1 using 1:7 with linespoints ls 6 title "D6: Normal"

unset multiplot
