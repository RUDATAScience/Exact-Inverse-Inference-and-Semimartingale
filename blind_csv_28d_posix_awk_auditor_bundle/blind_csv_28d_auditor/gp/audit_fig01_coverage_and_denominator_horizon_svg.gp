set datafile separator ","
set grid back lc rgb "#D8DEE9" lw 0.9 dt 3
set border lw 1.2 lc rgb "#2E3440"
set terminal svg size 1608,720 enhanced font "Sans,11"
set output "blind_csv_28d_auditor/plots/audit_fig01_coverage_and_denominator_horizon.svg"
set multiplot layout 1,2 title "2-Stage Blind CSV 28-Digit Auditor: Coverage and Irreducible Denominator Horizon" font ",13"

set xrange [0.35:10.65]
set xtics noenhanced rotate by -22 font ",9"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.28

set title "(A) Certified 28-Digit Coverage vs Safe Abstention (%)"
set ylabel "Cell Share (%)"
set yrange [0:116]
set key top right box opaque font ",8"
plot "blind_csv_28d_auditor/output/04_gnuplot_column_metrics.csv" every ::1 using ($1-0.15):4:xtic(3) with boxes lc rgb "#27AE60" title "Certified 28-Digit Truth (%)", \
     "" every ::1 using ($1+0.15):5 with boxes lc rgb "#E67E22" title "Gate-5 Safe Abstention (%)"

set title "(B) Recovered Denominator Scale log10(Q) vs float64 Scalar Limit"
set ylabel "Irreducible Denominator Scale log10(Q)"
set yrange [0:15.74]
set arrow 1 from 0.35,7.827 to 10.65,7.827 nohead lc rgb "#C0392B" lw 1.8 dt 2
set arrow 2 from 0.35,13.350 to 10.65,13.350 nohead lc rgb "#2980B9" lw 1.8 dt 3
set key top right box opaque font ",8"
plot "blind_csv_28d_auditor/output/04_gnuplot_column_metrics.csv" every ::1 using ($1-0.15):7:xtic(3) with boxes lc rgb "#2980B9" title "Median log10(Certified Q)", \
     "" every ::1 using ($1+0.15):11 with boxes lc rgb "#16A085" title "Max log10(Certified Q)", \
     1/0 with lines lc rgb "#C0392B" lw 1.8 dt 2 title "Scalar float64 Limit (2^{26}: 7.83)", \
     1/0 with lines lc rgb "#2980B9" lw 1.8 dt 3 title "Scalar 28d CF Horizon (13.35)"
unset arrow 1
unset arrow 2

unset multiplot
