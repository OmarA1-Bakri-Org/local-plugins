#!/usr/bin/env bats
# Tests for library modules in hooks/lib/

load test_helper

setup() {
  setup_test_tmp

  # Export variables expected by library modules
  export HARNESS_SESSION_ID="test-session"
  export HARNESS_PROJECT_ROOT="$TEST_TMP"
  export HARNESS_LOG_DIR="${TEST_TMP}/.claude/task-harness/logs"

  # Create mock state for testing
  create_mock_state "test-session" "running" "0"
  export HARNESS_STATE_FILE="${TEST_TMP}/.claude/task-harness/sessions/test-session.json"

  mkdir -p "$HARNESS_LOG_DIR"
}

teardown() {
  teardown_test_tmp
}

#######################################
# Logging Module Tests
#######################################

@test "logging.sh sources without error" {
  run bash -c "source '${LIB_DIR}/logging.sh'"
  assert_success
}

@test "logging.sh defines log_info function" {
  source "${LIB_DIR}/logging.sh"
  [[ $(type -t log_info) == "function" ]]
}

@test "logging.sh defines log_error function" {
  source "${LIB_DIR}/logging.sh"
  [[ $(type -t log_error) == "function" ]]
}

@test "logging.sh defines log_debug function" {
  source "${LIB_DIR}/logging.sh"
  [[ $(type -t log_debug) == "function" ]]
}

@test "logging.sh defines log_warn function" {
  source "${LIB_DIR}/logging.sh"
  [[ $(type -t log_warn) == "function" ]]
}

@test "log_info outputs to stderr" {
  source "${LIB_DIR}/logging.sh"
  output=$(log_info "test message" 2>&1)
  [[ "$output" == *"test message"* ]]
}

@test "log_error outputs to stderr" {
  source "${LIB_DIR}/logging.sh"
  output=$(log_error "error message" 2>&1)
  [[ "$output" == *"error message"* ]]
}

#######################################
# State Module Tests
#######################################

@test "state.sh sources without error" {
  source "${LIB_DIR}/logging.sh"
  run bash -c "source '${LIB_DIR}/logging.sh' && source '${LIB_DIR}/state.sh'"
  assert_success
}

@test "state.sh defines get_harness_status function" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"
  [[ $(type -t get_harness_status) == "function" ]]
}

@test "get_harness_status returns correct status" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  status=$(get_harness_status)
  [[ "$status" == "running" ]]
}

@test "get_current_task_index returns 0 for new session" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  index=$(get_current_task_index)
  [[ "$index" == "0" ]]
}

@test "get_total_tasks returns correct count" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  total=$(get_total_tasks)
  [[ "$total" == "3" ]]
}

@test "get_task_name returns correct name" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  name=$(get_task_name 0)
  [[ "$name" == "First Task" ]]

  name=$(get_task_name 1)
  [[ "$name" == "Second Task" ]]
}

@test "get_completion_promise returns promise text" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  promise=$(get_completion_promise 0)
  [[ "$promise" == "TASK_1_COMPLETE" ]]
}

@test "get_retry_count returns 0 for new task" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  count=$(get_retry_count 0)
  [[ "$count" == "0" ]]
}

@test "mark_task_complete updates task status" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  mark_task_complete 0

  status=$(jq -r '.tasks[0].status' "$HARNESS_STATE_FILE")
  [[ "$status" == "completed" ]]
}

@test "increment_retry_count increments counter" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  increment_retry_count 0

  count=$(jq -r '.tasks[0].retryCount' "$HARNESS_STATE_FILE")
  [[ "$count" == "1" ]]

  increment_retry_count 0

  count=$(jq -r '.tasks[0].retryCount' "$HARNESS_STATE_FILE")
  [[ "$count" == "2" ]]
}

@test "update_harness_status changes session status" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  update_harness_status "completed" "All done"

  status=$(jq -r '.status' "$HARNESS_STATE_FILE")
  [[ "$status" == "completed" ]]
}

#######################################
# Validation Module Tests
#######################################

@test "validation.sh sources without error" {
  source "${LIB_DIR}/logging.sh"
  run bash -c "source '${LIB_DIR}/logging.sh' && source '${LIB_DIR}/validation.sh'"
  assert_success
}

@test "validation.sh defines run_validation function" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/validation.sh"
  [[ $(type -t run_validation) == "function" ]]
}

@test "validate_required_files passes when files exist" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/validation.sh"

  # Create required files
  mkdir -p "${TEST_TMP}/src"
  touch "${TEST_TMP}/src/main.js"

  cd "$TEST_TMP"
  run validate_required_files '["src/main.js"]'
  assert_success
}

@test "validate_required_files fails when files missing" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/validation.sh"

  cd "$TEST_TMP"
  run validate_required_files '["nonexistent.js"]'
  assert_failure
}

#######################################
# Git Module Tests
#######################################

@test "git.sh sources without error" {
  source "${LIB_DIR}/logging.sh"
  run bash -c "source '${LIB_DIR}/logging.sh' && source '${LIB_DIR}/git.sh'"
  assert_success
}

@test "git.sh defines is_git_repo function" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/git.sh"
  [[ $(type -t is_git_repo) == "function" ]]
}

@test "git.sh defines get_current_branch function" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/git.sh"
  [[ $(type -t get_current_branch) == "function" ]]
}

@test "git.sh defines perform_auto_commit function" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/git.sh"
  [[ $(type -t perform_auto_commit) == "function" ]]
}

@test "is_git_repo returns false for non-git directory" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/git.sh"

  cd "$TEST_TMP"
  run is_git_repo
  assert_failure
}

@test "is_git_repo returns true for git directory" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/git.sh"

  cd "$TEST_TMP"
  git init -q

  run is_git_repo
  assert_success
}

#######################################
# Prompt Module Tests
#######################################

@test "prompt.sh sources without error" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"
  run bash -c "source '${LIB_DIR}/logging.sh' && source '${LIB_DIR}/state.sh' && source '${LIB_DIR}/prompt.sh'"
  assert_success
}

@test "prompt.sh defines inject_dynamic_task_prompt function" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"
  source "${LIB_DIR}/prompt.sh"
  [[ $(type -t inject_dynamic_task_prompt) == "function" ]]
}

@test "prompt.sh defines build_previous_work_context function" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"
  source "${LIB_DIR}/prompt.sh"
  [[ $(type -t build_previous_work_context) == "function" ]]
}

#######################################
# Integration Tests
#######################################

@test "all library modules can be sourced together" {
  run bash -c "
    source '${LIB_DIR}/logging.sh'
    source '${LIB_DIR}/validation.sh'
    source '${LIB_DIR}/state.sh'
    source '${LIB_DIR}/prompt.sh'
    source '${LIB_DIR}/git.sh'
    echo 'All modules loaded successfully'
  "
  assert_success
  assert_output_contains "All modules loaded successfully"
}

@test "library modules work with mock state" {
  source "${LIB_DIR}/logging.sh"
  source "${LIB_DIR}/state.sh"

  # Test a sequence of state operations
  status=$(get_harness_status)
  [[ "$status" == "running" ]]

  task_name=$(get_task_name 0)
  [[ "$task_name" == "First Task" ]]

  mark_task_complete 0

  completed_status=$(jq -r '.tasks[0].status' "$HARNESS_STATE_FILE")
  [[ "$completed_status" == "completed" ]]
}
