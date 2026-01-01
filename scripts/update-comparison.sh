#!/usr/bin/env bash
# update-comparison.sh - Generate comparison report from all runs
# Usage: ./scripts/update-comparison.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
RUNS_DIR="${ROOT_DIR}/runs"
REPORT="${ROOT_DIR}/reports/comparison.md"

mkdir -p "${ROOT_DIR}/reports"

# Start report
cat > "$REPORT" << 'EOF'
# LLM Evaluation Comparison Report

Generated: TIMESTAMP

## Results Summary

| Run | Model | Task | Tests | Types | Lint | CC | Server | Endpoints | Time | Score |
|-----|-------|------|-------|-------|------|----|--------|-----------|------|-------|
EOF

# Replace timestamp
sed -i "s/TIMESTAMP/$(date '+%Y-%m-%d %H:%M')/" "$REPORT"

# Process each run
for results_file in "$RUNS_DIR"/*/results.json; do
    if [[ ! -f "$results_file" ]]; then
        continue
    fi
    
    RUN_DIR=$(dirname "$results_file")
    RUN_NAME=$(basename "$RUN_DIR")
    
    # Parse JSON (simple grep approach to avoid jq dependency)
    get_json() {
        grep "\"$1\":" "$results_file" | sed 's/.*: *//' | tr -d '",[]' | head -1
    }
    
    MODEL=$(get_json "model")
    TASK=$(get_json "task")
    DURATION=$(get_json "duration_seconds")
    TESTS_PASS=$(grep '"tests_pass"' "$results_file" | grep -oE '\[[0-9]+, [0-9]+\]' | tr -d '[]' | sed 's/, /\//')
    TYPE_CHECK=$(get_json "type_check")
    LINT_CLEAN=$(get_json "lint_clean")
    COMPLEXITY=$(get_json "complexity_avg")
    SERVER=$(get_json "server_starts")
    ENDPOINTS=$(grep '"endpoints_respond"' "$results_file" | grep -oE '\[[0-9]+, [0-9]+\]' | tr -d '[]' | sed 's/, /\//')
    SCORE=$(get_json "total_score")
    
    # Convert booleans to checkmarks
    [[ "$TYPE_CHECK" == "true" ]] && TYPE_CHECK="✓" || TYPE_CHECK="✗"
    [[ "$LINT_CLEAN" == "true" ]] && LINT_CLEAN="✓" || LINT_CLEAN="✗"
    [[ "$SERVER" == "true" ]] && SERVER="✓" || SERVER="✗"
    
    # Convert duration to minutes
    DURATION_MIN=$((DURATION / 60))m
    
    echo "| ${RUN_NAME:0:20} | ${MODEL} | ${TASK} | ${TESTS_PASS} | ${TYPE_CHECK} | ${LINT_CLEAN} | ${COMPLEXITY} | ${SERVER} | ${ENDPOINTS} | ${DURATION_MIN} | ${SCORE}% |" >> "$REPORT"
done

# Add scoring explanation
cat >> "$REPORT" << 'EOF'

## Scoring Formula

| Metric | Weight | Calculation |
|--------|--------|-------------|
| Tests | 35% | `(passed / total) × 35` |
| Types | 10% | 10 if passes, 0 otherwise |
| Lint | 10% | 10 if passes, 0 otherwise |
| Complexity | 15% | 15 if ≤5, 10 if ≤10, 5 if ≤15, 0 otherwise |
| Server | 15% | 15 if starts, 0 otherwise |
| Endpoints | 15% | `(passed / total) × 15` |

## Notes

- **CC** = Cyclomatic Complexity (average)
- Lower complexity scores indicate simpler, more maintainable code
- Time excludes human intervention time
EOF

echo "✓ Comparison report updated: ${REPORT}"
