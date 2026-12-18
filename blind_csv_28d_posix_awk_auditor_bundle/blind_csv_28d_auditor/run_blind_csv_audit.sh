#!/bin/sh
# ==============================================================================
# run_blind_csv_audit.sh : Standalone POSIX sh + POSIX awk CLI Runner
# Usage examples:
#   1) Inspect CSV columns only (pure POSIX awk, zero Python required):
#      ./blind_csv_28d_auditor/run_blind_csv_audit.sh --inspect-only path/to/data.csv
#   2) Audit a single column (by 1-based index or column name):
#      ./blind_csv_28d_auditor/run_blind_csv_audit.sh --csv path/to/data.csv --cols "2"
#   3) Audit multiple columns with automatic horizontal coupled-LLL discovery:
#      ./blind_csv_28d_auditor/run_blind_csv_audit.sh --csv path/to/data.csv --cols "2,4,6-9,11" --coupled AUTO
# ==============================================================================
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
if command -v gawk >/dev/null 2>&1; then
    AWK_EXEC="gawk --posix"
else
    AWK_EXEC="awk"
fi

CSV_FILE=""
COLS_SPEC="ALL_NUMERIC"
COUPLED_SPEC="AUTO"
INSPECT_ONLY=0

while [ $# -gt 0 ]; do
    case "$1" in
        --inspect-only)
            INSPECT_ONLY=1
            CSV_FILE="$2"
            shift 2
            ;;
        --csv)
            CSV_FILE="$2"
            shift 2
            ;;
        --cols)
            COLS_SPEC="$2"
            shift 2
            ;;
        --coupled)
            COUPLED_SPEC="$2"
            shift 2
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

if [ "$INSPECT_ONLY" -eq 1 ]; then
    $AWK_EXEC -f "$SCRIPT_DIR/awk/csv_schema_inspector.awk" "$CSV_FILE"
    exit 0
fi

PYTHONPATH="$SCRIPT_DIR/py" python3 "$SCRIPT_DIR/py/run_audit_pipeline.py" \
    --audit-dir "$SCRIPT_DIR" \
    --csv "$CSV_FILE" \
    --cols "$COLS_SPEC" \
    --coupled "$COUPLED_SPEC"

PYTHONPATH="$SCRIPT_DIR/py" python3 "$SCRIPT_DIR/py/render_audit_plots.py" \
    --audit-dir "$SCRIPT_DIR"
