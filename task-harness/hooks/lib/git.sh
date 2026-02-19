#!/bin/bash
# Task Harness - Git Operations Module
# Provides functions for auto-commit and git operations

# Source logging if not already loaded
[[ -z "${LOG_LEVELS[INFO]+x}" ]] && source "${BASH_SOURCE%/*}/logging.sh"

#######################################
# Commit Result Storage
#######################################

# Store commit result in task state
# Usage: store_commit_result <task_index> <commit_hash> <status> <message>
store_commit_result() {
  local task_index=$1
  local commit_hash=$2
  local status=$3
  local message=$4
  local state_file="${HARNESS_STATE_FILE}"
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  # Escape quotes in message for JSON
  message="${message//\"/\\\"}"
  message="${message//$'\n'/\\n}"

  local tmp_file="${state_file}.tmp"
  if [[ -n "$commit_hash" ]]; then
    jq ".tasks[$task_index].commit = {
      hash: \"$commit_hash\",
      message: \"$message\",
      timestamp: \"$timestamp\",
      status: \"$status\"
    }" "$state_file" > "$tmp_file" 2>/dev/null
  else
    jq ".tasks[$task_index].commit = {
      hash: null,
      message: \"$message\",
      timestamp: \"$timestamp\",
      status: \"$status\"
    }" "$state_file" > "$tmp_file" 2>/dev/null
  fi
  mv "$tmp_file" "$state_file" 2>/dev/null || true

  log_info "Stored commit result ($status) in task state"
}

#######################################
# Auto-Commit
#######################################

# Perform auto-commit after task completion
# Usage: perform_auto_commit <task_index>
perform_auto_commit() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  local auto_commit=$(jq -r '.onTaskComplete.autoCommit // false' "$state_file" 2>/dev/null)

  if [[ "$auto_commit" != "true" ]]; then
    log_debug "Auto-commit disabled, skipping"
    return 0
  fi

  cd "$project_root" 2>/dev/null || return 1

  # Check if we're in a git repository
  if ! git rev-parse --git-dir &>/dev/null 2>&1; then
    log_warn "Not a git repository, skipping auto-commit"
    return 0
  fi

  # Check for uncommitted changes
  local has_changes=false
  if ! git diff --quiet HEAD 2>/dev/null; then
    has_changes=true
  elif ! git diff --cached --quiet 2>/dev/null; then
    has_changes=true
  elif [[ -n "$(git ls-files --others --exclude-standard 2>/dev/null)" ]]; then
    has_changes=true
  fi

  if [[ "$has_changes" != "true" ]]; then
    log_info "No changes to commit for task $task_index"
    return 0
  fi

  # Get commit message template and task details
  local template=$(jq -r '.onTaskComplete.commitMessageTemplate // "feat({task_id}): {task_name}"' "$state_file" 2>/dev/null)
  local task_id=$(jq -r ".tasks[$task_index].id // \"task-$task_index\"" "$state_file" 2>/dev/null)
  local task_name=$(jq -r ".tasks[$task_index].name // \"Task $task_index\"" "$state_file" 2>/dev/null)
  local task_phase=$(jq -r ".tasks[$task_index].phase // \"default\"" "$state_file" 2>/dev/null)
  local session_id=$(jq -r '.sessionId // "unknown"' "$state_file" 2>/dev/null)

  # Expand placeholders in commit message
  local commit_msg="$template"
  commit_msg="${commit_msg//\{task_id\}/$task_id}"
  commit_msg="${commit_msg//\{task_name\}/$task_name}"
  commit_msg="${commit_msg//\{task_index\}/$task_index}"
  commit_msg="${commit_msg//\{phase\}/$task_phase}"
  commit_msg="${commit_msg//\{session_id\}/$session_id}"

  log_info "Auto-committing changes for task: $task_name"
  log_debug "Commit message: $commit_msg"

  # Stage all changes
  if ! git add -A 2>&1; then
    log_error "Failed to stage changes"
    store_commit_result "$task_index" "" "failed" "Failed to stage changes"
    return 1
  fi

  # Perform commit
  local commit_output commit_hash

  if commit_output=$(git commit -m "$commit_msg" 2>&1); then
    commit_hash=$(git rev-parse --short HEAD 2>/dev/null)
    log_info "Successfully committed: $commit_hash"
    store_commit_result "$task_index" "$commit_hash" "success" "$commit_msg"
    return 0
  else
    # Handle "nothing to commit"
    if echo "$commit_output" | grep -q "nothing to commit"; then
      log_info "Nothing to commit (working tree clean)"
      store_commit_result "$task_index" "" "skipped" "Nothing to commit"
      return 0
    fi

    log_error "Commit failed: $commit_output"
    store_commit_result "$task_index" "" "failed" "$commit_output"
    return 1
  fi
}

#######################################
# Git Queries
#######################################

# Check if current directory is a git repository
# Usage: is_git_repo
is_git_repo() {
  git rev-parse --git-dir &>/dev/null 2>&1
}

# Get current branch name
# Usage: get_current_branch
get_current_branch() {
  git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown"
}

# Get short commit hash of HEAD
# Usage: get_head_short_hash
get_head_short_hash() {
  git rev-parse --short HEAD 2>/dev/null || echo "unknown"
}

# Check if there are uncommitted changes
# Usage: has_uncommitted_changes
has_uncommitted_changes() {
  ! git diff --quiet HEAD 2>/dev/null || \
  ! git diff --cached --quiet 2>/dev/null || \
  [[ -n "$(git ls-files --others --exclude-standard 2>/dev/null)" ]]
}
