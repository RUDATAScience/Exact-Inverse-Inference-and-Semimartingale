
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
set output "audit_28digit_exp/plots/fig05_fourier_sawtooth_drift_verification.svg"
set title "Lemma 4 Verification: Exact Sawtooth-Fourier Characteristic Drift beta_e(q) vs Monte Carlo (m=100, m'=25)" font ",13"
set xlabel "Binomial Minority Parameter q"
set ylabel "Per-Step Octave Rounding Drift |beta_e| (in ulp_e units)"
set xrange [0.005:0.51]
set yrange [-0.01:0.35]
set key top right box opaque font ",10"

plot "audit_28digit_exp/csv/07_exp2_fourier_sawtooth_drift.csv" every ::1 using 1:7 with lines lc rgb "#95A5A6" lw 2.2 dt 2 title "Lemma 4(2) Exponential Decay Upper Envelope", \
     "" every ::1 using 1:6 with lines lc rgb "#1F77B4" lw 2.6 title "Lemma 4(2) Exact Sawtooth-Fourier Formula |beta_e|", \
     "" every ::1 using 1:9 with points lc rgb "#D92B2B" pt 7 ps 1.35 title "Empirical Monte Carlo |beta_e| (250,000 trials/pt)"
