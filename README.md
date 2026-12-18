# R28 Arbitrary Precision & Rational Reconstruction Framework

[![Architecture: Zero-Dependency Single HTML](https://img.shields.io/badge/Architecture-Single--File_HTML5%2FES2020-0f172a)](#quick-start--deployment)
[![Oracle: 42-Digit Guarded BigInt](https://img.shields.io/badge/Oracle-42--Digit_Fixed--Point_(G42)-059669)](#mathematical-architecture--solver-suite)
[![Cross-Audit: POSIX awk | Python 3 | Casio fx-JP900](https://img.shields.io/badge/Cross--Audit-POSIX_awk_%7C_Python_3_%7C_Calculator-0284c7)](#tri-system-independent-cross-verification)
[![Rounding: IEEE 754-2019 RNE](https://img.shields.io/badge/Rounding-IEEE_754--2019_ROUND__HALF__EVEN-475569)](#overview)
[![License: MIT](https://img.shields.io/badge/License-MIT-334155)](#license)

A self-contained, browser-native numerical forensics and rational reconstruction workbench (`index.html`) for recovering **certified 28-significant-digit ground-truth values** from rounded, truncated, or floating-point-degraded statistics.

Built with **zero external JavaScript libraries or runtime dependencies**, the framework evaluates **60 real-world benchmark datasets (`D01`–`D60`)** across **6 scientific and industrial domains**, sweeping retained decimal input precision from $p = 2$ to $p = 28$ digits (**1,620 phase-transition trajectories** in total) against a **42-digit guarded fixed-point `BigInt` oracle (`G42`)**.

---

## Overview

Published empirical metrics, sensor telemetry streams, and standard `binary32` / `binary64` pipelines routinely suffer from catastrophic cancellation, decimal-to-binary representation drift, early iteration stopping, and low-precision table rounding. Naive continued-fraction expansion overfits rounding noise, while standard double-precision (`float64`, ~15.95 decimal digits) cannot isolate rational denominators exceeding the Farey resolution horizon $Q^* > 2^{26} \approx 6.71 \times 10^7$ from a single scalar observation.

**R28** integrates four complementary mathematical solvers (**S1–S4**) with a tri-system independent verification studio (**pure POSIX `awk`**, **standard-library Python 3**, and **15-digit scientific calculator two-stage modular arithmetic**) to audit forward floating-point drift and reconstruct exact closed-form structures up to 28 IEEE 754-2019 `ROUND_HALF_EVEN` decimal digits.

### Key Capabilities

- **42-Digit Guarded Fixed-Point Oracle (`R28.Oracle`)**: Native `BigInt` arithmetic scaled by $10^{42}$ providing exact rational reduction, Newton integer square roots, hyperbolic `atanh` natural logarithms, argument-reduced `exp`, Taylor/continued-fraction `erf`/`erfc`, and IEEE 754-2019 round-to-nearest-even (`RNE`) formatting to 28 digits.
- **Universal $p = 2 \dots 28$ Phase-Transition Sweep (`R28.SweepEngine`)**: Measures exact digit recovery across 27 input precision levels simultaneously against unguarded continued fractions and standard `IEEE 754 binary64` evaluation.
- **Semimartingale Forward-Inverse Pareto Auditor (`R28.AuditS4`)**: Contrasts naive `binary32` summation, Kahan compensation, standard `binary32`-input `TwoSum`, `binary64` accumulation, and **S4 Split-Input `TwoSum`** against the Legendre inverse-recovery boundary $1 / (2{Q^*}^2)$.
- **Interactive 28-Digit Mantissa Diff Inspector & Responsive SVG Visuals**: Character-level green/rose mantissa divergence highlighting, theoretical vs. empirical phase-transition curves, S4 error-trajectory plots, and a 60-dataset $\times$ 27-precision global heatmap.
- **Custom Rounded-Statistic Forensic Lab (`R28.CustomSolver`)**: Accepts user-supplied rounded scalars or comma-separated vectors, scanning Gates 1–4 simultaneously and ranking candidate closed forms by Minimum Description Length (MDL) bit complexity.
- **Manuscript & Archive Exporters (`R28.Exporter`)**: One-click generation of 60-dataset summary CSVs, full 1,620-trajectory CSVs, Zenodo-ready JSON bundles, and width-constrained LuaLaTeX / XeLaTeX `tabularx` + `booktabs` tables.

---

## Mathematical Architecture & Solver Suite

The solver suite corresponds to six theoretical recovery horizons (Theorems 1–6); exact transition points vary across datasets according to magnitude $\lfloor \log_{10}|x^*| \rfloor$, denominator structure $Q^*$, and local curvature:

| Solver / Gate | Mathematical Class | Core Method | Theoretical Horizon ($p^*$) |
| :--- | :--- | :--- | :--- |
| **S1** (Gate 1) | `RATIONAL_SCALAR` | Morozov discrepancy-tube early-stopping continued fractions | $p_{\mathrm{rat}}^* = 2 + \lfloor \log_{10}|x^*| \rfloor + 2\log_{10} Q^*$ |
| **S2** (Gate 2) | `COUPLED_VECTOR_LLL` | de Weger fraction-free integer Gram–Schmidt LLL basis reduction ($K$ coupled components + holdout validation) | $p_{\mathrm{vec}}^*(K) \approx 1 + \frac{K+1}{K}\log_{10} Q^*$ |
| **S3-Alg** (Gate 3) | `QUADRATIC_ALGEBRAIC` | Quadratic squaring reduction ($y = x^2$) with Jacobian-inflated tube CF + 42-digit Newton `sqrt` | $p_{\mathrm{alg}}^* = 2 + \log_{10}(4.5) + \lfloor \log_{10}(P^*/Q^*) \rfloor + 2\log_{10} Q^*$ |
| **S3-A** (Gate 4) | `TRANSCENDENTAL_LOG` | Quotient-CF logarithmic sieve over rational log bases $\ln(N/\mathrm{df})$ + MDL selection + `atanh` series | $p_{\mathrm{log}}^* = \max\!\left(p_{\mathrm{sep}},\, 2 + \log_{10}(2|\mathcal{D}|q_{\mathrm{tf}}^2)\right)$ |
| **S3-B** (Gate 5) | `IMPLICIT_ROOT` | 42-digit fixed-point Newton defect correction on transversal roots $F(x^*)=0,\; F'(x^*)\neq 0$ | Quadratic doubling from coarse $p \ge 2$ initial guesses ($p_{s+1} \gtrsim 2p_s - \log_{10}\kappa_N$) |
| **S4 + S1** (Gate 6) | `FORWARD_SUM_SEQUENCE` | Rational two-word input splitting ($X_k = X_{\mathrm{hi}} + X_{\mathrm{lo}}$) + Knuth error-free `TwoSum` + terminal S1 CF | Terminal error $\|S_N - x^*\| < \frac{1}{2{Q^*}^2}$ (Legendre radius) |

---

## 60 Real-World Benchmark Datasets (`D01`–`D60`)

All 60 datasets are embedded directly in `index.html` (Parts 11–40) with full raw parameters, `binary64` drift reproductions, exact rational or 42-digit oracle specifications, and step-by-step hand-verification derivations.

| ID Range | Domain | Representative Benchmark Problems |
| :--- | :--- | :--- |
| **`D01`–`D10`** | **Medical & Clinical Epidemiology** | Rare-event vaccine adverse-event variance, Welch's $t$-statistic, Mantel–Haenszel odds ratios, Kaplan–Meier survival products, Cox proportional-hazards partial-likelihood MLE root, multi-center mixed-model weights, compartmental SIR basic reproduction & ICU occupancy vectors. |
| **`D11`–`D20`** | **Economics & Input–Output** | Shifted CPI inflation variance, Herfindahl–Hirschman Index (HHI), 4-sector Leontief inverse $(I-A)^{-1}$ multiplier vector, real GDP log-growth rate, Gini coefficient, CES elasticity, Cobb–Douglas Solow TFP log-residual, 12-region Anderson–van Wincoop gravity trade LLL vector, 128-household $FGT_2$ poverty severity, 5-year CAPEX IRR root. |
| **`D21`–`D30`** | **Finance, Securities & Actuarial** | 64-tick limit-order-book VWAP, annualized Sharpe ratio, 4-asset Markowitz efficient-frontier KKT weight vector, 10-year semi-annual bond YTM (20th-degree simultaneous Horner root), Black–Scholes European call implied volatility (Vega-Newton with 42-digit `erf`), fixed-rate loan balance small-rate cancellation, non-life Chain-Ladder 8-branch ultimate loss-ratio LLL, USD/JPY covered interest parity log-spread, Basel F-IRB 96-obligor Expected Loss, term-life net level premium. |
| **`D31`–`D40`** | **Engineering & Infrastructure** | 128-span highway tunnel lining laser-scanned crack area ratio, 3-axis bridge MEMS accelerometer RMS, 4-DOF steel bridge truss FEM stiffness inverse displacements, turbulent pipe Colebrook–White friction factor root, DUV lithography Beer–Lambert thin-film attenuation, Wheatstone quarter-bridge strain-gauge differential output, 5-bus meshed HV power grid 8-line DC PTDF vector, IEC 61508 SIL-4 1oo3 redundant safety `PFD_avg` five-nines cancellation, 300mm wafer 128-die defect density, high-eccentricity Kepler eccentric anomaly root. |
| **`D41`–`D50`** | **AI, Machine Learning & Data Science** | Transformer INT4-quantized 16-dim embedding cosine similarity, RAG Okapi/Lucene BM25+ log-IDF relevance score, multi-target Ridge regression Gram-inverse weights, deep neural network softmax temperature scaling root, 128-sample probabilistic Brier score mean, imbalanced anomaly-detection Matthews Correlation Coefficient (MCC), MLOps Population Stability Index (Jeffreys KL drift), 4-node Personalized PageRank ($\alpha=0.85$) stationary vector, LLM-as-a-Judge 3-class Cohen's $\kappa$, RLHF Bradley–Terry pairwise reward MLE root. |
| **`D51`–`D60`** | **Physics & Social Demographics** | Ultra-relativistic particle beam Lorentz factor $\gamma = 1/\sqrt{1-\beta^2}$, 7-cohort demographic Total Fertility Rate (TFR), sociological occupational mobility absorbing Markov fundamental matrix $(I-Q)^{-1}$, Tsiolkovsky rocket $\Delta v$, 128-district municipal welfare solo-elderly census ratio, Curie–Weiss mean-field Ising spontaneous magnetization $m = \tanh(1.25m)$, longitudinal SEM fit index RMSEA, 12-level canonical Gibbs partition occupancy vector, municipal panel Difference-in-Differences (DiD) budget-offset cancellation, quantum Planck blackbody Wien's displacement universal constant root. |

---

## Tri-System Independent Cross-Verification

For every dataset `D01`–`D60` and any selected retained precision $p \in [2, 28]$, Tab 3 (**Cross-Verification Code Studio**) dynamically generates three independent verification artifacts:

1. **Standalone Pure POSIX `awk` Verifier (`R28.AwkStudio`)**
   - Uses a custom **Base-$10^7$ arbitrary-precision limb library** where intermediate limb products stay bounded by $10^{14} < 2^{53}$, avoiding IEEE-754 integer mantissa overflow across `mawk`, `nawk`, BSD `awk`, BusyBox `awk`, and `gawk` (without requiring `gawk -M` / MPFR).
   - Performs Euclidean `gcd` reduction, live S1 Morozov tube continued-fraction recovery, and exact 28-digit `ROUND_HALF_EVEN` decimal division.

2. **Zero-Dependency Python 3 Verifier (`R28.PythonStudio`)**
   - Uses only Python's standard `math`, `fractions.Fraction`, and 75-digit guarded `decimal.Decimal` (`ROUND_HALF_EVEN`).
   - Contrasts standard `float64` drift against S1, S2 fraction-free LLL, S3-Alg, S3-A, and S3-B exact recovery.

3. **Scientific Calculator 2-Stage Modular Workbench (`R28.HandCalcStudio`)**
   - Designed for 15-digit internal-precision scientific calculators (such as **Casio `fx-JP900` / ClassWiz**).
   - Decomposes any exact rational $P^* / Q^*$ into an upper 14-digit quotient $D_{\mathrm{hi}}$, an exact modular remainder $R_{\mathrm{hi}}$ (and raw $R_{14} = (P^* \times 10^{14}) \bmod Q^*$), a lower 14-digit quotient $D_{\mathrm{lo}}$, and an explicit $2 R_{28} \gtrless Q_{\mathrm{norm}}$ even-tie check.

### Running Exported CLI Verifiers

```bash
# 1. Run an exported standalone POSIX awk verifier (works with mawk, nawk, or gawk)
awk -f verify_d31_p12.awk

# 2. Run an exported zero-dependency Python 3 verifier
python3 verify_d31_p12.py
```

---

## Quick Start & Deployment

### Local Usage

No build step, bundler, Node.js runtime, or internet connection is required:

```bash
git clone [https://github.com/](https://github.com/)<your-org-or-username>/<repo-name>.git
cd <repo-name>
# Open index.html directly in any modern browser (Chrome, Edge, Firefox, Safari)
```

Keyboard shortcuts inside the workbench:
- `[` : Decrease retained input precision $p$ by 1 digit
- `]` : Increase retained input precision $p$ by 1 digit

### Static Hosting (Cloudflare Pages / GitHub Pages)

Because the entire framework resides in `index.html` with inline SVG rendering and modular `<script id="r28-part-01-...">` through `<script id="r28-part-60-...">` blocks:

- **Cloudflare Pages**: Connect the repository (or upload the directory via Direct Upload) with **Build command**: *(leave empty)* and **Build output directory**: `/`.
- **GitHub Pages**: Enable Pages from the `main` branch (`/ (root)`).

---

## Codebase Structure (`index.html` Modular 60-Part Layout)

| Part Range | Module Namespace | Responsibility |
| :--- | :--- | :--- |
| **Parts 01–10** | `R28.Oracle`, `R28.SolverS1`–`S4`, `R28.CodeGen` | Core metadata registry, 42-digit `BigInt` transcendental/algebraic oracle, Morozov tube CF, de Weger integer LLL, S3 algebraic/log/Newton solvers, Split-Input `TwoSum`, dataset registration factory. |
| **Parts 11–15** | `D01`–`D10` (`MEDICAL`) | Clinical epidemiology, biostatistics, survival analysis, and infectious-disease compartmental datasets. |
| **Parts 16–20** | `D11`–`D20` (`ECON`) | Macroeconomics, Leontief input–output LLL, gravity trade flows, FGT poverty, and IRR datasets. |
| **Parts 21–25** | `D21`–`D30` (`FINANCE`) | Market microstructure VWAP, Markowitz KKT LLL, bond YTM, Black–Scholes IV, Chain-Ladder LLL, and actuarial datasets. |
| **Parts 26–30** | `D31`–`D40` (`ENG`) | Structural health monitoring, FEM stiffness LLL, Colebrook–White hydraulics, power-grid PTDF LLL, SIL-4 reliability, and orbital mechanics datasets. |
| **Parts 31–35** | `D41`–`D50` (`AI`) | Quantized LLM embeddings, BM25+, Ridge LLL, softmax calibration, Brier loss, MCC, PSI drift, PageRank LLL, Cohen's $\kappa$, and RLHF Bradley–Terry datasets. |
| **Parts 36–40** | `D51`–`D60` (`PHYS`) | Relativistic kinematics, demography, occupational mobility LLL, statistical mechanics Ising/Gibbs, SEM RMSEA, panel DiD, and quantum blackbody datasets. |
| **Parts 41–45** | `R28.SweepEngine`, `AuditS4`, `DigitDiff`, `ChartsSVG` | Universal 27-level precision sweep engine, S4 forward-inverse auditor, theoretical horizon calculator, and responsive SVG chart/heatmap renderers. |
| **Parts 46–51** | `R28.AwkStudio`, `PythonStudio`, `HandCalcStudio`, `CustomSolver`, `Certifier`, `Exporter` | POSIX `awk` & Python 3 script generators, Casio 2-stage modular calculator workbench, custom multi-gate solver, 1,620-trajectory batch certifier, CSV/JSON/LaTeX `tabularx` exporters. |
| **Parts 52–60** | `R28.ThemeCSS`, `UIState`, `*View`, `AppController`, `SelfTest` | Overflow-guarded dark-slate responsive UI, filterable 60-dataset catalog, interactive tabs, automated startup self-test suite, and DOM bootloader. |

---

## Reproducible Manuscript Exports

From **Tab 4 (Global 60 Matrix & Manuscript Export)**, researchers can export:

- `r28_60datasets_summary.csv`: Per-dataset theoretical horizon $p_{\mathrm{thm}}^*$, empirical phase-transition $p_{\mathrm{emp}}^*$, `float32` / `float64` recovery accuracy, S4 audit flags, and certified 28-digit ground truth.
- `r28_1620trajectories_full_sweep.csv`: Complete 1,620-row sweep log across every dataset and retained precision $p = 2 \dots 28$.
- `r28_zenodo_benchmark_bundle.json`: Structured archival metadata and results payload suitable for Zenodo deposition.
- **LuaLaTeX / XeLaTeX `tabularx` Tables**: Pre-formatted `\begin{tabularx}{\textwidth}` tables (`\usepackage{booktabs,tabularx}`) constrained to `\textwidth` to prevent right-margin horizontal overflow in academic manuscripts.

---

## Citation

If you use this framework, benchmark datasets, or cross-verification scripts in academic work, please cite:

```bibtex
@software{kawahata2026r28,
  author       = {Kawahata, Yasuko},
  title        = {{R28 Arbitrary Precision \& Rational Reconstruction Framework: 28-Digit Exact Recovery and Forensic Audit Across 60 Real-World Datasets}},
  year         = {2026},
  version      = {2026.12-R28-60DS},
  note         = {ORCID: 0000-0001-8459-0906},
  url          = {[https://github.com/](https://github.com/)<your-org-or-username>/<repo-name>}
}
```

---

## License

Released under the [MIT License](LICENSE).
