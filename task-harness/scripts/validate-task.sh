#!/bin/bash
# Standalone Task Validation Runner
# Executes validation command for a specific task

set -uo pipefail

#######################################
# Usage
#######################################

usage() {
  echo "Usage: $0 <session-id> <task-index>"
  echo ""
  echo "Arguments:"
  echo "  session-id  Task harness session ID"
  echo "  task-index  Index of task to validate (0-based)"
  exit 1
}

#######################################
# Main
#######################################

SESSION_ID="${1:-}"
TASK_INDEX="${2:-}"

if [[ -z "$SESSION_ID" || -z "$TASK_INDEX" ]]; then
  usage
fi

HARNESS_DIR=".claude/task-harness"
STATE_FILE="${HARNESS_DIR}/sessions/${SESSION_ID}.json"

if [[ ! -f "$STATE_FILE" ]]; then
  echo "ERROR: Session not found: $SESSION_ID"
  exit 1
fi

# Get validation command
VALIDATION_CMD=$(jq -r ".tasks[$TASK_INDEX].validation.command // \"true\"" "$STATE_FILE")
VALIDATION_TYPE=$(jq -r ".tasks[$TASK_INDEX].validation.type // \"exit_code\"" "$STATE_FILE")
TASK_NAME=$(jq -r ".tasks[$TASK_INDEX].name // \"Task $TASK_INDEX\"" "$STATE_FILE")

echo "Validating task: $TASK_NAME"
echo "Validation type: $VALIDATION_TYPE"
echo "Command: $VALIDATION_CMD"
echo ""

if [[ "$VALIDATION_CMD" == "true" || "$VALIDATION_CMD" == "null" || -z "$VALIDATION_CMD" ]]; then
  echo "No validation command configured - auto-pass"
  echo ""
  echo "RESULT: PASSED"
  exit 0
fi

# Execute validation
echo "Running validation..."
echo "----------------------------------------"

OUTPUT=$(eval "$VALIDATION_CMD" 2>&1) || EXIT_CODE=$?
EXIT_CODE=${EXIT_CODE:-0}

echo "$OUTPUT"
echo "----------------------------------------"
echo ""
echo "Exit code: $EXIT_CODE"

# Save validation result
RESULT_FILE="${HARNESS_DIR}/validation/task-${TASK_INDEX}-$(date +%s).json"
mkdir -p "${HARNESS_DIR}/validation" 2>/dev/null || true

jq -n \
  --arg cmd "$VALIDATION_CMD" \
  --arg output "$OUTPUT" \
  --arg taskName "$TASK_NAME" \
  --argjson taskIndex "$TASK_INDEX" \
  --argjson code "$EXIT_CODE" \
  '{
    taskIndex: $taskIndex,
    taskName: $taskName,
    command: $cmd,
    exitCode: $code,
    output: $output,
    timestamp: (now | todate),
    passed: ($code == 0)
  }' > "$RESULT_FILE"

echo "Result saved to: $RESULT_FILE"
echo ""

if [[ $EXIT_CODE -eq 0 ]]; then
  echo "RESULT: PASSED"
  exit 0
else
  echo "RESULT: FAILED"
  exit 1
fi
