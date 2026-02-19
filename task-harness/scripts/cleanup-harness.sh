#!/bin/bash
# Cleanup Task Harness Session
# Archives or removes session files

set -uo pipefail

#######################################
# Usage
#######################################

usage() {
  echo "Usage: $0 <session-id> [--archive|--delete]"
  echo ""
  echo "Arguments:"
  echo "  session-id  Task harness session ID"
  echo "  --archive   Archive session files (default)"
  echo "  --delete    Permanently delete session files"
  exit 1
}

#######################################
# Main
#######################################

SESSION_ID="${1:-}"
ACTION="${2:---archive}"

if [[ -z "$SESSION_ID" ]]; then
  usage
fi

HARNESS_DIR=".claude/task-harness"
STATE_FILE="${HARNESS_DIR}/sessions/${SESSION_ID}.json"
LOG_FILE="${HARNESS_DIR}/logs/${SESSION_ID}.log"

if [[ ! -f "$STATE_FILE" ]]; then
  echo "ERROR: Session not found: $SESSION_ID"
  exit 1
fi

# Get session info
HARNESS_NAME=$(jq -r '.harnessName // "unknown"' "$STATE_FILE")
STATUS=$(jq -r '.status // "unknown"' "$STATE_FILE")

echo "Session: $SESSION_ID"
echo "Harness: $HARNESS_NAME"
echo "Status: $STATUS"
echo ""

if [[ "$ACTION" == "--delete" ]]; then
  echo "Deleting session files..."

  rm -f "$STATE_FILE" 2>/dev/null || true
  rm -f "$LOG_FILE" 2>/dev/null || true
  rm -f "${HARNESS_DIR}/validation/task-*" 2>/dev/null || true
  rm -f "${HARNESS_DIR}/checkpoints/${SESSION_ID}-*" 2>/dev/null || true

  echo "Session deleted."
else
  # Archive
  ARCHIVE_DIR="${HARNESS_DIR}/archive"
  mkdir -p "$ARCHIVE_DIR"

  ARCHIVE_NAME="${SESSION_ID}-$(date +%Y%m%d-%H%M%S)"
  ARCHIVE_PATH="${ARCHIVE_DIR}/${ARCHIVE_NAME}"
  mkdir -p "$ARCHIVE_PATH"

  echo "Archiving session files to: $ARCHIVE_PATH"

  cp "$STATE_FILE" "$ARCHIVE_PATH/" 2>/dev/null || true
  cp "$LOG_FILE" "$ARCHIVE_PATH/" 2>/dev/null || true

  # Copy validation files for this session
  for f in "${HARNESS_DIR}/validation/task-"*; do
    if [[ -f "$f" ]]; then
      cp "$f" "$ARCHIVE_PATH/" 2>/dev/null || true
    fi
  done

  # Copy checkpoints
  for f in "${HARNESS_DIR}/checkpoints/${SESSION_ID}-"*; do
    if [[ -f "$f" ]]; then
      cp "$f" "$ARCHIVE_PATH/" 2>/dev/null || true
    fi
  done

  # Remove original files
  rm -f "$STATE_FILE" 2>/dev/null || true
  rm -f "$LOG_FILE" 2>/dev/null || true

  echo "Session archived."
fi

echo "Done."
