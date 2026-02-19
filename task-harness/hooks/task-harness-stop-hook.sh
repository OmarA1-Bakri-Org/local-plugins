#!/bin/bash
# Task Harness Stop Hook (Refactored v3.1)
# Modularized version using lib/ components

set -uo pipefail

#######################################
# Configuration
#######################################

HOOK_INPUT=$(cat)
PROJECT_ROOT=$(echo "$HOOK_INPUT" | jq -r '.cwd // "."' 2>/dev/null || echo ".")
TRANSCRIPT_PATH=$(echo "$HOOK_INPUT" | jq -r '.transcript_path // ""' 2>/dev/null || echo "")

# Derive session ID from transcript path or use fallback
if [[ -n "$TRANSCRIPT_PATH" ]]; then
  SESSION_ID=$(basename "$TRANSCRIPT_PATH" .md 2>/dev/null || echo "default")
else
  SESSION_ID="default"
fi

HARNESS_DIR="${PROJECT_ROOT}/.claude/task-harness"
HARNESS_STATE="${HARNESS_DIR}/sessions/${SESSION_ID}.json"
RALPH_STATE="${PROJECT_ROOT}/.claude/ralph-loops/${SESSION_ID}.md"

# Export for library modules
export HARNESS_SESSION_ID="$SESSION_ID"
export HARNESS_STATE_FILE="$HARNESS_STATE"
export HARNESS_PROJECT_ROOT="$PROJECT_ROOT"
export HARNESS_RALPH_STATE="$RALPH_STATE"
export HARNESS_LOG_DIR="${HARNESS_DIR}/logs"

#######################################
# Load Library Modules
#######################################

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${SCRIPT_DIR}/lib"

# Source all library modules
source "${LIB_DIR}/logging.sh"
source "${LIB_DIR}/validation.sh"
source "${LIB_DIR}/state.sh"
source "${LIB_DIR}/prompt.sh"
source "${LIB_DIR}/git.sh"

#######################################
# Main Logic
#######################################

main() {
  # 1. Check if task harness session exists
  if [[ ! -f "$HARNESS_STATE" ]]; then
    # No active task harness - let ralph-loop handle it
    exit 0
  fi

  log_info "Stop hook triggered for session: $SESSION_ID"

  # 2. Load harness state
  local status=$(get_harness_status)

  if [[ "$status" != "running" ]]; then
    log_info "Harness not running (status: $status), exiting"
    exit 0
  fi

  local current_task_index=$(get_current_task_index)
  local total_tasks=$(get_total_tasks)
  local current_task_name=$(get_task_name "$current_task_index")
  local completion_promise=$(get_completion_promise "$current_task_index")
  local retry_count=$(get_retry_count "$current_task_index")
  local max_retries=$(get_max_retries)

  log_info "Current task: $current_task_name (index: $current_task_index, total: $total_tasks)"

  # 3. Check for completion promise in transcript
  local promise_found=false
  local blocked_found=false

  if [[ -n "$TRANSCRIPT_PATH" && -f "$TRANSCRIPT_PATH" ]]; then
    if grep -q "<promise>$completion_promise</promise>" "$TRANSCRIPT_PATH" 2>/dev/null; then
      promise_found=true
      log_info "Completion promise found: $completion_promise"
    fi
    if grep -q "<promise>BLOCKED</promise>" "$TRANSCRIPT_PATH" 2>/dev/null; then
      blocked_found=true
      log_warn "BLOCKED promise found"
    fi
  fi

  # 4. Handle BLOCKED state (only if completion promise NOT found)
  if [[ "$blocked_found" == "true" && "$promise_found" == "false" ]]; then
    log_error "Task is blocked, halting harness"
    update_harness_status "blocked" "Task $current_task_name reported BLOCKED"
    exit 0
  fi

  # 5. If completion promise found, run validation
  if [[ "$promise_found" == "true" ]]; then
    log_info "Running validation for task: $current_task_name"

    if run_validation "$current_task_index"; then
      log_info "Validation passed for task: $current_task_name"

      # Capture task outputs and context before marking complete
      capture_task_outputs "$current_task_index"

      # Auto-commit if enabled (after capture, before mark_complete)
      perform_auto_commit "$current_task_index"

      mark_task_complete "$current_task_index"

      # Advance to next task
      local next_index=$((current_task_index + 1))
      if [[ $next_index -ge $total_tasks ]]; then
        log_info "All tasks complete!"
        update_harness_status "completed" "All $total_tasks tasks done"
        exit 0
      fi
      advance_to_next_task "$next_index"
      inject_dynamic_task_prompt "$next_index"
    else
      log_warn "Validation failed for task: $current_task_name (attempt $((retry_count + 1)))"

      if [[ $retry_count -ge $max_retries ]]; then
        log_error "Max retries exceeded for task: $current_task_name"
        update_harness_status "failed" "Task $current_task_name failed after $max_retries retries"
        exit 0
      else
        # Increment retry count and re-inject with error context
        increment_retry_count "$current_task_index"
        inject_retry_prompt "$current_task_index"
      fi
    fi
  else
    # No completion promise - let ralph-loop continue iterating
    log_debug "No completion promise found, continuing iteration"
    increment_iteration "$current_task_index"
  fi
}

#######################################
# Entry Point
#######################################

main "$@"
