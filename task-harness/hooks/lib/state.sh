#!/bin/bash
# Task Harness - State Management Module
# Provides functions for managing session state

# Source logging if not already loaded
[[ -z "${LOG_LEVELS[INFO]+x}" ]] && source "${BASH_SOURCE%/*}/logging.sh"

#######################################
# Task State Updates
#######################################

# Mark a task as complete
# Usage: mark_task_complete <task_index>
mark_task_complete() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  local tmp_file="${state_file}.tmp"
  jq ".tasks[$task_index].status = \"complete\" | .tasks[$task_index].completedAt = \"$timestamp\"" \
    "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true

  log_info "Marked task $task_index as complete"
}

# Advance to the next task
# Usage: advance_to_next_task <next_index>
advance_to_next_task() {
  local next_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  local tmp_file="${state_file}.tmp"
  jq ".currentTaskIndex = $next_index | .tasks[$next_index].status = \"in_progress\" | .tasks[$next_index].startedAt = \"$timestamp\"" \
    "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true

  log_info "Advanced to task $next_index"
}

# Increment retry count for a task
# Usage: increment_retry_count <task_index>
increment_retry_count() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  local current_retry=$(jq -r ".tasks[$task_index].retryCount // 0" "$state_file")
  local new_retry=$((current_retry + 1))

  local tmp_file="${state_file}.tmp"
  jq ".tasks[$task_index].retryCount = $new_retry" "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true

  log_info "Incremented retry count to $new_retry for task $task_index"
}

# Increment iteration count for a task
# Usage: increment_iteration <task_index>
increment_iteration() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  local current_iter=$(jq -r ".tasks[$task_index].iteration // 0" "$state_file")
  local new_iter=$((current_iter + 1))

  local tmp_file="${state_file}.tmp"
  jq ".tasks[$task_index].iteration = $new_iter" "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true
}

#######################################
# Session State Updates
#######################################

# Update the overall harness status
# Usage: update_harness_status <new_status> <message>
update_harness_status() {
  local new_status=$1
  local message=$2
  local state_file="${HARNESS_STATE_FILE}"
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  local tmp_file="${state_file}.tmp"
  jq ".status = \"$new_status\" | .completedAt = \"$timestamp\" | .finalMessage = \"$message\"" \
    "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true

  log_info "Updated harness status to: $new_status ($message)"
}

#######################################
# Context Capture
#######################################

# Capture task outputs and context
# Usage: capture_task_outputs <task_index>
capture_task_outputs() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  cd "$project_root" 2>/dev/null || true

  local git_diff="" files_changed=""

  if command -v git &> /dev/null && [[ -d ".git" ]]; then
    files_changed=$(git diff --name-only HEAD~1 2>/dev/null | head -20 || echo "")
    git_diff=$(git diff HEAD~1 --stat 2>/dev/null | head -30 || echo "")
  fi

  local tmp_file="${state_file}.tmp"
  jq ".tasks[$task_index].context = {
    filesChanged: \"$files_changed\",
    gitDiffSummary: \"$git_diff\"
  }" "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true

  log_info "Captured context for task $task_index"
}

#######################################
# State Queries
#######################################

# Get current task index
# Usage: get_current_task_index
get_current_task_index() {
  local state_file="${HARNESS_STATE_FILE}"
  [[ -z "$state_file" || ! -f "$state_file" ]] && echo "0" && return
  jq -r '.currentTaskIndex // 0' "$state_file"
}

# Get total task count
# Usage: get_total_tasks
get_total_tasks() {
  local state_file="${HARNESS_STATE_FILE}"
  [[ -z "$state_file" || ! -f "$state_file" ]] && echo "0" && return
  jq -r '.tasks | length' "$state_file"
}

# Get task name by index
# Usage: get_task_name <task_index>
get_task_name() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  [[ -z "$state_file" || ! -f "$state_file" ]] && echo "Task $task_index" && return
  jq -r ".tasks[$task_index].name // \"Task $task_index\"" "$state_file"
}

# Get completion promise for a task
# Usage: get_completion_promise <task_index>
get_completion_promise() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  [[ -z "$state_file" || ! -f "$state_file" ]] && echo "TASK_COMPLETE" && return
  jq -r ".tasks[$task_index].completionPromise // \"TASK_COMPLETE\"" "$state_file"
}

# Get harness status
# Usage: get_harness_status
get_harness_status() {
  local state_file="${HARNESS_STATE_FILE}"
  [[ -z "$state_file" || ! -f "$state_file" ]] && echo "unknown" && return
  jq -r '.status // "unknown"' "$state_file"
}

# Get retry count for a task
# Usage: get_retry_count <task_index>
get_retry_count() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  [[ -z "$state_file" || ! -f "$state_file" ]] && echo "0" && return
  jq -r ".tasks[$task_index].retryCount // 0" "$state_file"
}

# Get max retries from config
# Usage: get_max_retries
get_max_retries() {
  local state_file="${HARNESS_STATE_FILE}"
  [[ -z "$state_file" || ! -f "$state_file" ]] && echo "2" && return
  jq -r '.maxRetries // 2' "$state_file"
}
