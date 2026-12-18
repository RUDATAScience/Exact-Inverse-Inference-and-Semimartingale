set datafile separator ","
set grid back lc rgb "#D8DEE9" lw 0.9 dt 3
set border lw 1.2 lc rgb "#2E3440"
set terminal svg size 1608,720 enhanced font "Sans,11"
set output "blind_csv_28d_auditor/plots/audit_fig03_router_gate_and_verification.svg"
set multiplot layout 1,2 title "2-Stage Router Gate Allocation and Precision Verification" font ",13"

set xrange [0.35:8.65]
set yrange [0:292.80]
set xtics noenhanced rotate by -22 font ",9"
set style fill solid 0.85 border lc rgb "#222222"
set boxwidth 0.52
set title "(A) Cell Allocation Across Stage-1 / Stage-2 Gates"
set ylabel "Audited Cell Count"
set key top right box opaque font ",8"
plot "blind_csv_28d_auditor/output/06_gnuplot_gate_counts.csv" every ::1 using 1:4:xtic(3) with boxes lc rgb "#2980B9" title "Certified 28-Digit Cells", \
     "" every ::1 using 1:5 with boxes lc rgb "#E67E22" title "Safe-Abstained Cells"

set xrange [0.35:10.65]
set xtics noenhanced rotate by -22 font ",9"
set yrange [0:116]
set boxwidth 0.22
set title "(B) Blind Router vs Unclassified Naive CF Decision Accuracy (%)"
set ylabel "Verified Accuracy / Hallucination Rate (%)"
set key top right box opaque font ",8"
plot "blind_csv_28d_auditor/output/04_gnuplot_column_metrics.csv" every ::1 using ($1-0.23):9:xtic(3) with boxes lc rgb "#95A5A6" title "Unclassified Naive CF Acc (%)", \
     "" every ::1 using ($1+0.00):10 with boxes lc rgb "#27AE60" title "2-Stage Blind Router Acc (%)", \
     "" every ::1 using ($1+0.23):13 with boxes lc rgb "#C0392B" title "False 28d Hallucination (%)"


unset multiplot
