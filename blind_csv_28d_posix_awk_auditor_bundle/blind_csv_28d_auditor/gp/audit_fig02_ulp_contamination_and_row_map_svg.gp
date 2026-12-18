set datafile separator ","
set grid back lc rgb "#D8DEE9" lw 0.9 dt 3
set border lw 1.2 lc rgb "#2E3440"
set terminal svg size 1608,720 enhanced font "Sans,11"
set output "blind_csv_28d_auditor/plots/audit_fig02_ulp_contamination_and_row_map.svg"
set multiplot layout 1,2 title "Forward Noise Removal (in float64 ULPs) and Row-Level Certification Map" font ",13"

set xrange [0.35:10.65]
set xtics noenhanced rotate by -22 font ",9"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.28

set title "(A) Forward Noise Removed by 28d Recovery (float64 ULP Units)"
set ylabel "Deviation |Certified 28d - Input| (float64 ULPs, Log)"
set logscale y 10
set yrange [0.0005:11859755.17]
set arrow 3 from 0.35,0.5 to 10.65,0.5 nohead lc rgb "#7F8C8D" lw 1.6 dt 2
set key top right box opaque font ",8"
plot "blind_csv_28d_auditor/output/04_gnuplot_column_metrics.csv" every ::1 using ($1-0.15):8:xtic(3) with boxes lc rgb "#8E44AD" title "Median ULP Correction", \
     "" every ::1 using ($1+0.15):12 with boxes lc rgb "#D35400" title "Max ULP Correction", \
     1/0 with lines lc rgb "#7F8C8D" lw 1.6 dt 2 title "Clean 0.5-ULP Rounding Floor"
unset arrow 3
unset logscale y

set xtics autofreq rotate by 0 font ",9"
set xrange [0.2:48.80]
set yrange [-1.6:15.74]
set title "(B) Row-by-Row Cell Certification and Denominator Map"
set xlabel "CSV Data Row Index"
set ylabel "log10(Certified Q)  [Safe Abstain plotted at -0.75]"
set arrow 4 from 0.2,0.0 to 48.80,0.0 nohead lc rgb "#555555" lw 1.1 dt 3
set key top right box opaque font ",8"
plot "blind_csv_28d_auditor/output/05a_gnuplot_certified_cells.csv" every ::1 using 1:4 with points pt 7 ps 0.85 lc rgb "#27AE60" title "CERTIFIED 28d Cell (log10 Q)", \
     "blind_csv_28d_auditor/output/05b_gnuplot_abstained_cells.csv" every ::1 using 1:4 with points pt 2 ps 1.05 lw 1.6 lc rgb "#C0392B" title "SAFE ABSTAIN Cell (y = -0.75)"
unset arrow 4

unset multiplot
