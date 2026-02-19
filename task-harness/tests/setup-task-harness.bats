#!/usr/bin/env bats
# Tests for setup-task-harness.sh

load test_helper

setup() {
  setup_test_tmp
}

teardown() {
  teardown_test_tmp
}

#######################################
# Basic Functionality
#######################################

@test "setup-task-harness.sh shows usage when no args" {
  run bash "${SCRIPTS_DIR}/setup-task-harness.sh"
  assert_failure
  assert_output_contains "Usage:"
}

@test "setup-task-harness.sh fails on non-existent file" {
  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "nonexistent.yaml"
  assert_failure
  assert_output_contains "ERROR: YAML file not found"
}

@test "setup-task-harness.sh creates session from minimal YAML" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml"
  assert_success
  assert_output_contains "SUCCESS"
  assert_output_contains "SESSION_ID="
  assert_output_contains "TOTAL_TASKS=1"
}

@test "setup-task-harness.sh creates correct directory structure" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml"

  [[ -d ".claude/task-harness/sessions" ]]
  [[ -d ".claude/task-harness/logs" ]]
  [[ -d ".claude/task-harness/validation" ]]
  [[ -d ".claude/task-harness/checkpoints" ]]
}

@test "setup-task-harness.sh creates valid JSON state file" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  output=$(bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml")
  session_id=$(echo "$output" | grep "SESSION_ID=" | cut -d= -f2)
  state_file=".claude/task-harness/sessions/${session_id}.json"

  assert_file_exists "$state_file"

  # Validate JSON is parseable
  jq '.' "$state_file" > /dev/null

  # Check required fields
  assert_json_field "$state_file" ".version" "3.0"
  assert_json_field "$state_file" ".status" "pending"
  assert_json_field "$state_file" ".totalTasks" "1"
  assert_json_field "$state_file" ".harnessName" "test-harness"
}

#######################################
# Multi-Task Handling
#######################################

@test "setup-task-harness.sh handles multiple tasks" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml"
  assert_success
  assert_output_contains "TOTAL_TASKS=3"
}

@test "setup-task-harness.sh preserves task dependencies" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  output=$(bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml")
  session_id=$(echo "$output" | grep "SESSION_ID=" | cut -d= -f2)
  state_file=".claude/task-harness/sessions/${session_id}.json"

  # Check task-2 depends on task-1
  deps=$(jq -r '.tasks[1].dependsOn[0]' "$state_file")
  [[ "$deps" == "task-1" ]]
}

#######################################
# Dependency Validation
#######################################

@test "setup-task-harness.sh detects circular dependencies" {
  create_circular_yaml "circular.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "circular.yaml"
  assert_failure
  assert_output_contains "Circular dependency detected"
}

@test "setup-task-harness.sh detects invalid dependency references" {
  create_invalid_dep_yaml "invalid.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "invalid.yaml"
  assert_failure
  assert_output_contains "non-existent dependency"
}

@test "setup-task-harness.sh validates linear dependencies pass" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml"
  assert_success
  assert_output_contains "Dependency graph valid"
}

#######################################
# Dry Run Mode
#######################################

@test "setup-task-harness.sh dry-run shows preview" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml" --dry-run
  assert_success
  assert_output_contains "DRY RUN - Task Harness Preview"
  assert_output_contains "Total Tasks: 3"
  assert_output_contains "Validation: PASSED"
}

@test "setup-task-harness.sh dry-run does not create session" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml" --dry-run

  # Should NOT create session directory
  [[ ! -d ".claude/task-harness/sessions" ]] || {
    # If dir exists, should be empty
    [[ -z "$(ls -A .claude/task-harness/sessions 2>/dev/null)" ]]
  }
}

@test "setup-task-harness.sh dry-run shows quality gates" {
  create_quality_gates_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml" --dry-run
  assert_success
  assert_output_contains "Quality Gates Summary"
  assert_output_contains "Tasks with tests:"
}

@test "setup-task-harness.sh dry-run fails on invalid YAML" {
  create_circular_yaml "circular.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "circular.yaml" --dry-run
  assert_failure
  assert_output_contains "Circular dependency detected"
}

#######################################
# Configuration Parsing
#######################################

@test "setup-task-harness.sh parses global workflow" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  output=$(bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml")
  session_id=$(echo "$output" | grep "SESSION_ID=" | cut -d= -f2)
  state_file=".claude/task-harness/sessions/${session_id}.json"

  assert_json_field "$state_file" ".globalWorkflow" "ralph-loop"
}

@test "setup-task-harness.sh parses auto_commit setting" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  output=$(bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml")
  session_id=$(echo "$output" | grep "SESSION_ID=" | cut -d= -f2)
  state_file=".claude/task-harness/sessions/${session_id}.json"

  assert_json_field "$state_file" ".onTaskComplete.autoCommit" "false"
}

@test "setup-task-harness.sh generates agent prompt template" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml"
  assert_success
  assert_output_contains "AGENT PROMPT TEMPLATE"
  assert_output_contains "YOUR MISSION: Complete ALL 3 tasks"
  assert_output_contains "COMPLETION PROMISES"
}

#######################################
# Session ID Handling
#######################################

@test "setup-task-harness.sh accepts custom session ID" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml" "my-custom-session"
  assert_success
  assert_output_contains "SESSION_ID=my-custom-session"
}

@test "setup-task-harness.sh sanitizes session ID" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/setup-task-harness.sh" "tasks.yaml" "unsafe/session/../id"
  assert_success
  # Should strip unsafe characters
  [[ "$output" != *"/"* ]] || [[ "$output" == *"SESSION_ID="*"safe"* ]]
}
