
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

set terminal svg size 1740,1140 enhanced font "Sans,11"
set output "audit_28digit_exp/plots/fig07_master_6dist_comparison_dashboard.svg"
set multiplot layout 2,2 title "Cross-Distribution Master Synthesis: Skewness, Kurtosis, 28-Digit Recovery Thresholds, Drift & Topology Collapse" font ",14"

set xrange [0.35:6.65]
set xtics rotate by -18 font ",10"
set style fill solid 0.82 border lc rgb "#222222"

# Panel A: 歪度・超過尖度プロファイル
set title "(A) Empirical Skewness & Excess Kurtosis Profile"
set ylabel "Moment Value"
set boxwidth 0.30
set key top right box opaque font ",9"
plot "audit_28digit_exp/csv/10_master_6dist_comparison_summary.csv" every ::1 using ($1-0.16):7:xtic(3) with boxes lc rgb "#2980B9" title "Empirical Skewness", \
     "" every ::1 using ($1+0.16):8 with boxes lc rgb "#E67E22" title "Empirical Excess Kurtosis"

# Panel B: 95% 28桁完全復元閾値桁数 p_95* & 安全有効桁数 p_safe
set title "(B) Required Digits for 95% Exact 28-Digit Recovery & Topology Safety"
set ylabel "Significant Decimal Digits p"
set yrange [0:24]
set boxwidth 0.20
set arrow 10 from 0.35,15.955 to 6.65,15.955 nohead lc rgb "#C0392B" lw 1.8 dt 2
plot "audit_28digit_exp/csv/10_master_6dist_comparison_summary.csv" every ::1 using ($1-0.24):10:xtic(3) with boxes lc rgb "#27AE60" title "p95* (Sample Variance)", \
     "" every ::1 using ($1-0.00):11 with boxes lc rgb "#8E44AD" title "p95* (Algebraic Z-score)", \
     "" every ::1 using ($1+0.24):12 with boxes lc rgb "#C0392B" title "p95* (Large-Q Compound > binary64)"
unset arrow 10
unset yrange

# Panel C: RMSE スケーリング指数 alpha (0.5 = マルチンゲール拡散 vs 1.0 = 線形ドリフト)
set title "(C) Error Scaling Exponent alpha (log RMSE ~ alpha log n)"
set ylabel "Scaling Exponent alpha"
set yrange [0:1.15]
set boxwidth 0.44
set arrow 11 from 0.35,0.50 to 6.65,0.50 nohead lc rgb "#16A085" lw 1.8 dt 2
set arrow 12 from 0.35,1.00 to 6.65,1.00 nohead lc rgb "#D92B2B" lw 1.8 dt 4
plot "audit_28digit_exp/csv/10_master_6dist_comparison_summary.csv" every ::1 using 1:14:xtic(3) with boxes lc rgb "#34495E" title "Empirical Slope alpha (0.5=Martingale, 1.0=Drift)"
unset arrow 11
unset arrow 12
unset yrange

# Panel D: 100万回試行の正規化ドリフト |D_n|/u と トポロジー崩壊確率 (%)
set title "(D) 1M-Trial Drift |D_n|/u (Left Axis) & Collapse P(tau<=n | gamma=8) (Right Axis)"
set ylabel "Normalized Drift |D_n| / u_{32}"
set y2label "Topology Collapse Rate (%)"
set y2tics
set y2range [0:108]
set boxwidth 0.28
plot "audit_28digit_exp/csv/10_master_6dist_comparison_summary.csv" every ::1 using ($1-0.16):15:xtic(3) axes x1y1 with boxes lc rgb "#D35400" title "1M-Trial |Drift| / u (n=256)", \
     "" every ::1 using ($1+0.16):19 axes x1y2 with boxes lc rgb "#C0392B" title "Collapse P(tau<=n | gamma=8) (%)"
unset y2tics
unset y2label
unset y2range

unset multiplot
