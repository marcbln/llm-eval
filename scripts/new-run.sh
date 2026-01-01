#!/usr/bin/env bash
# new-run.sh - Create a new evaluation run folder
# Usage: ./scripts/new-run.sh <model-name> <task-name>

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

if [[ $# -lt 2 ]]; then
    echo "Usage: $0 <model-name> <task-name>"
    echo "Example: $0 claude-3.5-sonnet fastapi-search-service"
    exit 1
fi

MODEL_NAME="$1"
TASK_NAME="$2"
TIMESTAMP=$(date +%y%m%d_%H%M)
RUN_ID="${TIMESTAMP}_${MODEL_NAME}_${TASK_NAME}"
RUN_DIR="${ROOT_DIR}/runs/${RUN_ID}"

# Validate task exists
if [[ ! -d "${ROOT_DIR}/tasks/${TASK_NAME}" ]]; then
    echo "Error: Task '${TASK_NAME}' not found in tasks/"
    echo "Available tasks:"
    ls -1 "${ROOT_DIR}/tasks/" | grep -v "^_"
    exit 1
fi

# Create run directory structure
mkdir -p "${RUN_DIR}/workspace"

# Create meta.yaml
cat > "${RUN_DIR}/meta.yaml" << EOF
task: ${TASK_NAME}
model: ${MODEL_NAME}
started_at: $(date -Iseconds)
finished_at: null
interventions: 0
notes: ""
EOF

# Copy task config
cp "${ROOT_DIR}/tasks/${TASK_NAME}/config.yaml" "${RUN_DIR}/task_config.yaml"

echo "✓ Created run: ${RUN_DIR}"
echo ""
echo "Next steps:"
echo "  1. Open task plan: tasks/${TASK_NAME}/task.md"
echo "  2. Give the plan to ${MODEL_NAME} in Windsurf"
echo "  3. Have the model implement in: runs/${RUN_ID}/workspace/"
echo "  4. Run validation: ./scripts/validate.sh runs/${RUN_ID}"
