#!/usr/bin/env bash
# validate.sh - Run automated validation on a completed run
# Usage: ./scripts/validate.sh <run-folder>

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

if [[ $# -lt 1 ]]; then
    echo "Usage: $0 <run-folder>"
    echo "Example: $0 runs/251231_2230_claude-3.5-sonnet_fastapi-search-service"
    exit 1
fi

RUN_DIR="$1"
WORKSPACE="${RUN_DIR}/workspace"
CONFIG="${RUN_DIR}/task_config.yaml"
RESULTS="${RUN_DIR}/results.json"

if [[ ! -d "$WORKSPACE" ]]; then
    echo "Error: Workspace not found at ${WORKSPACE}"
    exit 1
fi

# Parse config using simple grep/sed (avoid yq dependency)
get_config() {
    grep "^  $1:" "$CONFIG" 2>/dev/null | sed 's/.*: *//' | tr -d '"' || echo ""
}

INSTALL_CMD=$(get_config "install")
TEST_CMD=$(get_config "test")
TYPECHECK_CMD=$(get_config "typecheck")
LINT_CMD=$(get_config "lint")
COMPLEXITY_CMD=$(get_config "complexity")
SERVER_CMD=$(grep -A1 "^server:" "$CONFIG" | grep "start:" | sed 's/.*: *//' | tr -d '"' || echo "")
WARMUP=$(grep -A2 "^server:" "$CONFIG" | grep "warmup_seconds:" | sed 's/.*: *//' || echo "3")
HEALTH_ENDPOINT=$(grep -A3 "^server:" "$CONFIG" | grep "health_endpoint:" | sed 's/.*: *//' | tr -d '"' || echo "/health")

cd "$WORKSPACE"

echo "=== LLM Evaluation Validation ==="
echo "Run: ${RUN_DIR}"
echo ""

# Initialize results
TESTS_PASSED=0
TESTS_TOTAL=0
TYPE_CHECK=false
LINT_CLEAN=false
COMPLEXITY_AVG=0
SERVER_STARTS=false
ENDPOINTS_PASSED=0
ENDPOINTS_TOTAL=0
START_TIME=$(date +%s)

# Install dependencies
echo "📦 Installing dependencies..."
if [[ -n "$INSTALL_CMD" ]]; then
    if eval "$INSTALL_CMD" > /dev/null 2>&1; then
        echo "   ✓ Dependencies installed"
    else
        echo "   ✗ Install failed"
    fi
fi

# Run tests
echo "🧪 Running tests..."
if [[ -n "$TEST_CMD" ]]; then
    TEST_OUTPUT=$(eval "$TEST_CMD" 2>&1) || true
    if echo "$TEST_OUTPUT" | grep -q "passed"; then
        TESTS_PASSED=$(echo "$TEST_OUTPUT" | grep -oE "[0-9]+ passed" | grep -oE "[0-9]+" || echo "0")
        TESTS_FAILED=$(echo "$TEST_OUTPUT" | grep -oE "[0-9]+ failed" | grep -oE "[0-9]+" || echo "0")
        TESTS_TOTAL=$((TESTS_PASSED + TESTS_FAILED))
        echo "   ✓ Tests: ${TESTS_PASSED}/${TESTS_TOTAL} passed"
    else
        echo "   ✗ Tests failed or not found"
    fi
fi

# Type checking
echo "🔍 Type checking..."
if [[ -n "$TYPECHECK_CMD" ]]; then
    if eval "$TYPECHECK_CMD" > /dev/null 2>&1; then
        TYPE_CHECK=true
        echo "   ✓ Type check passed"
    else
        echo "   ✗ Type check failed"
    fi
fi

# Linting
echo "🧹 Linting..."
if [[ -n "$LINT_CMD" ]]; then
    if eval "$LINT_CMD" > /dev/null 2>&1; then
        LINT_CLEAN=true
        echo "   ✓ Lint passed"
    else
        echo "   ✗ Lint failed"
    fi
fi

# Cyclomatic complexity
echo "📊 Measuring complexity..."
if [[ -n "$COMPLEXITY_CMD" ]]; then
    COMPLEXITY_OUTPUT=$(eval "$COMPLEXITY_CMD" 2>&1) || true
    COMPLEXITY_AVG=$(echo "$COMPLEXITY_OUTPUT" | grep -oE "Average complexity: [A-Z]? ?\([0-9.]+\)" | grep -oE "[0-9.]+" || echo "0")
    if [[ -n "$COMPLEXITY_AVG" && "$COMPLEXITY_AVG" != "0" ]]; then
        echo "   ✓ Average complexity: ${COMPLEXITY_AVG}"
    else
        COMPLEXITY_AVG=0
        echo "   ⚠ Could not measure complexity"
    fi
fi

# Server startup test
echo "🚀 Testing server startup..."
if [[ -n "$SERVER_CMD" ]]; then
    # Start server in background
    eval "$SERVER_CMD" > /dev/null 2>&1 &
    SERVER_PID=$!
    sleep "$WARMUP"
    
    if kill -0 "$SERVER_PID" 2>/dev/null; then
        SERVER_STARTS=true
        echo "   ✓ Server started (PID: ${SERVER_PID})"
        
        # Run smoke tests
        echo "🔌 Running endpoint tests..."
        ENDPOINTS_TOTAL=$(grep -c "path:" "$ROOT_DIR/$CONFIG" 2>/dev/null || echo "0")
        
        # Test health endpoint
        if curl -s -o /dev/null -w "%{http_code}" "http://localhost:8765${HEALTH_ENDPOINT}" | grep -q "200"; then
            ENDPOINTS_PASSED=$((ENDPOINTS_PASSED + 1))
            echo "   ✓ ${HEALTH_ENDPOINT} - 200 OK"
        else
            echo "   ✗ ${HEALTH_ENDPOINT} - failed"
        fi
        
        # Kill server
        kill "$SERVER_PID" 2>/dev/null || true
    else
        echo "   ✗ Server failed to start"
    fi
fi

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))

# Update meta.yaml with finish time
cd "$ROOT_DIR"
sed -i "s/finished_at: null/finished_at: $(date -Iseconds)/" "${RUN_DIR}/meta.yaml"

# Calculate score
calc_score() {
    local tests_score=0
    local type_score=0
    local lint_score=0
    local complexity_score=0
    local server_score=0
    local endpoint_score=0
    
    if [[ $TESTS_TOTAL -gt 0 ]]; then
        tests_score=$(echo "scale=2; ($TESTS_PASSED / $TESTS_TOTAL) * 35" | bc)
    fi
    
    if $TYPE_CHECK; then type_score=10; fi
    if $LINT_CLEAN; then lint_score=10; fi
    
    if (( $(echo "$COMPLEXITY_AVG <= 5" | bc -l) )); then
        complexity_score=15
    elif (( $(echo "$COMPLEXITY_AVG <= 10" | bc -l) )); then
        complexity_score=10
    elif (( $(echo "$COMPLEXITY_AVG <= 15" | bc -l) )); then
        complexity_score=5
    fi
    
    if $SERVER_STARTS; then server_score=15; fi
    
    if [[ $ENDPOINTS_TOTAL -gt 0 ]]; then
        endpoint_score=$(echo "scale=2; ($ENDPOINTS_PASSED / $ENDPOINTS_TOTAL) * 15" | bc)
    fi
    
    echo "scale=0; $tests_score + $type_score + $lint_score + $complexity_score + $server_score + $endpoint_score" | bc
}

TOTAL_SCORE=$(calc_score)

# Write results.json
cat > "$RESULTS" << EOF
{
  "task": "$(grep "^task:" "${RUN_DIR}/meta.yaml" | sed 's/task: //')",
  "model": "$(grep "^model:" "${RUN_DIR}/meta.yaml" | sed 's/model: //')",
  "started_at": "$(grep "^started_at:" "${RUN_DIR}/meta.yaml" | sed 's/started_at: //')",
  "finished_at": "$(grep "^finished_at:" "${RUN_DIR}/meta.yaml" | sed 's/finished_at: //')",
  "duration_seconds": ${DURATION},
  "interventions": $(grep "^interventions:" "${RUN_DIR}/meta.yaml" | sed 's/interventions: //'),
  "tests_pass": [${TESTS_PASSED}, ${TESTS_TOTAL}],
  "type_check": ${TYPE_CHECK},
  "lint_clean": ${LINT_CLEAN},
  "complexity_avg": ${COMPLEXITY_AVG:-0},
  "server_starts": ${SERVER_STARTS},
  "endpoints_respond": [${ENDPOINTS_PASSED}, ${ENDPOINTS_TOTAL}],
  "total_score": ${TOTAL_SCORE}
}
EOF

echo ""
echo "=== Results ==="
echo "Tests:      ${TESTS_PASSED}/${TESTS_TOTAL}"
echo "Type check: ${TYPE_CHECK}"
echo "Lint:       ${LINT_CLEAN}"
echo "Complexity: ${COMPLEXITY_AVG}"
echo "Server:     ${SERVER_STARTS}"
echo "Endpoints:  ${ENDPOINTS_PASSED}/${ENDPOINTS_TOTAL}"
echo "Duration:   ${DURATION}s"
echo "Score:      ${TOTAL_SCORE}%"
echo ""
echo "✓ Results saved to: ${RESULTS}"
