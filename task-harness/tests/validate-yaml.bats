#!/usr/bin/env bats
# Tests for validate-yaml.sh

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

@test "validate-yaml.sh shows usage when no args" {
  run bash "${SCRIPTS_DIR}/validate-yaml.sh"
  assert_failure
  assert_output_contains "Usage:"
}

@test "validate-yaml.sh fails on non-existent file" {
  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "nonexistent.yaml"
  assert_failure
  assert_output_contains "File not found"
}

@test "validate-yaml.sh validates minimal YAML successfully" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  assert_success
  assert_output_contains "VALID"
}

@test "validate-yaml.sh displays validation report" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  assert_success
  assert_output_contains "YAML Validation Report"
  assert_output_contains "File:"
  assert_output_contains "Status:"
}

#######################################
# Schema Validation
#######################################

@test "validate-yaml.sh warns on missing harness name" {
  cat > "${TEST_TMP}/no-name.yaml" << 'EOF'
harness:
  tasks:
    - id: task-1
      name: First Task
EOF
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "no-name.yaml"
  assert_success
  assert_output_contains "Missing harness.metadata.name"
}

@test "validate-yaml.sh fails on empty tasks array" {
  cat > "${TEST_TMP}/empty-tasks.yaml" << 'EOF'
harness:
  metadata:
    name: empty-harness
  tasks: []
EOF
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "empty-tasks.yaml"
  assert_failure
  assert_output_contains "No tasks defined"
}

@test "validate-yaml.sh fails on missing task ID" {
  cat > "${TEST_TMP}/no-id.yaml" << 'EOF'
harness:
  metadata:
    name: test
  tasks:
    - name: Task without ID
      objective: Do something
EOF
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "no-id.yaml"
  assert_failure
  assert_output_contains "missing"
  assert_output_contains "id"
}

#######################################
# Duplicate ID Detection
#######################################

@test "validate-yaml.sh detects duplicate task IDs" {
  create_duplicate_id_yaml "duplicate.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "duplicate.yaml"
  assert_failure
  assert_output_contains "Duplicate task ID"
}

@test "validate-yaml.sh passes with unique task IDs" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  assert_success
  [[ "$output" != *"Duplicate"* ]]
}

#######################################
# Dependency Validation
#######################################

@test "validate-yaml.sh detects circular dependencies" {
  create_circular_yaml "circular.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "circular.yaml"
  assert_failure
  assert_output_contains "Circular dependency"
}

@test "validate-yaml.sh detects invalid dependency references" {
  create_invalid_dep_yaml "invalid.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "invalid.yaml"
  assert_failure
  assert_output_contains "non-existent dependency"
}

@test "validate-yaml.sh passes valid dependency graph" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  assert_success
}

#######################################
# Quality Gates Summary
#######################################

@test "validate-yaml.sh counts quality gates" {
  create_quality_gates_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  assert_success
  assert_output_contains "Quality Gates"
  assert_output_contains "Tasks with tests:"
  assert_output_contains "Tasks with lint:"
  assert_output_contains "Tasks with typecheck:"
}

@test "validate-yaml.sh shows task summary" {
  create_multi_task_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  assert_success
  assert_output_contains "Task Summary"
  assert_output_contains "task-1"
  assert_output_contains "task-2"
  assert_output_contains "task-3"
}

#######################################
# Output Format
#######################################

@test "validate-yaml.sh shows ready message on success" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  assert_success
  assert_output_contains "Ready to start"
}

@test "validate-yaml.sh shows fix message on failure" {
  create_circular_yaml "circular.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/validate-yaml.sh" "circular.yaml"
  assert_failure
  assert_output_contains "Fix errors"
}

@test "validate-yaml.sh exit code is 0 on valid YAML" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  bash "${SCRIPTS_DIR}/validate-yaml.sh" "tasks.yaml"
  [[ $? -eq 0 ]]
}

@test "validate-yaml.sh exit code is 1 on invalid YAML" {
  create_circular_yaml "circular.yaml"
  cd "$TEST_TMP"

  bash "${SCRIPTS_DIR}/validate-yaml.sh" "circular.yaml" || exit_code=$?
  [[ $exit_code -eq 1 ]]
}
