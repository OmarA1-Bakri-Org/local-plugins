#!/bin/bash
# Bats Test Helper for Task Harness
# Common setup, fixtures, and utilities for all test files

#######################################
# Directories
#######################################

# Get absolute path to plugin root
PLUGIN_ROOT="$(cd "$(dirname "${BATS_TEST_DIRNAME}")" && pwd)"
SCRIPTS_DIR="${PLUGIN_ROOT}/scripts"
HOOKS_DIR="${PLUGIN_ROOT}/hooks"
LIB_DIR="${HOOKS_DIR}/lib"

# Test fixtures directory
FIXTURES_DIR="${BATS_TEST_DIRNAME}/fixtures"

# Temporary test directory (created per test)
TEST_TMP=""

#######################################
# Setup/Teardown
#######################################

# Create temporary test directory
setup_test_tmp() {
  TEST_TMP="$(mktemp -d)"
  export TEST_TMP
  cd "$TEST_TMP" || exit 1
}

# Clean up temporary test directory
teardown_test_tmp() {
  if [[ -n "$TEST_TMP" && -d "$TEST_TMP" ]]; then
    rm -rf "$TEST_TMP"
  fi
}

#######################################
# Fixture Helpers
#######################################

# Copy a fixture file to test temp directory
copy_fixture() {
  local fixture_name="$1"
  local dest="${2:-$fixture_name}"
  cp "${FIXTURES_DIR}/${fixture_name}" "${TEST_TMP}/${dest}"
}

# Create a minimal valid YAML fixture
create_minimal_yaml() {
  local file="${1:-tasks.yaml}"
  cat > "${TEST_TMP}/${file}" << 'EOF'
harness:
  metadata:
    name: test-harness
  global_config:
    max_retries: 2
  tasks:
    - id: task-1
      name: First Task
      objective: Complete the first task
EOF
}

# Create a multi-task YAML fixture
create_multi_task_yaml() {
  local file="${1:-tasks.yaml}"
  cat > "${TEST_TMP}/${file}" << 'EOF'
harness:
  metadata:
    name: multi-task-harness
  global_config:
    workflow: ralph-loop
    max_retries: 2
    on_task_complete:
      auto_commit: false
  tasks:
    - id: task-1
      name: First Task
      objective: Complete the first task
      completion_detection:
        promise_text: TASK_1_COMPLETE
    - id: task-2
      name: Second Task
      objective: Complete the second task
      depends_on: [task-1]
      completion_detection:
        promise_text: TASK_2_COMPLETE
    - id: task-3
      name: Third Task
      objective: Complete the third task
      depends_on: [task-2]
EOF
}

# Create a YAML with circular dependencies
create_circular_yaml() {
  local file="${1:-circular.yaml}"
  cat > "${TEST_TMP}/${file}" << 'EOF'
harness:
  metadata:
    name: circular-harness
  tasks:
    - id: task-a
      name: Task A
      depends_on: [task-c]
    - id: task-b
      name: Task B
      depends_on: [task-a]
    - id: task-c
      name: Task C
      depends_on: [task-b]
EOF
}

# Create a YAML with invalid dependency
create_invalid_dep_yaml() {
  local file="${1:-invalid-dep.yaml}"
  cat > "${TEST_TMP}/${file}" << 'EOF'
harness:
  metadata:
    name: invalid-dep-harness
  tasks:
    - id: task-1
      name: First Task
      depends_on: [non-existent-task]
EOF
}

# Create a YAML with duplicate task IDs
create_duplicate_id_yaml() {
  local file="${1:-duplicate.yaml}"
  cat > "${TEST_TMP}/${file}" << 'EOF'
harness:
  metadata:
    name: duplicate-harness
  tasks:
    - id: task-1
      name: First Task
    - id: task-1
      name: Duplicate Task
EOF
}

# Create a YAML with quality gates
create_quality_gates_yaml() {
  local file="${1:-quality-gates.yaml}"
  cat > "${TEST_TMP}/${file}" << 'EOF'
harness:
  metadata:
    name: quality-gates-harness
  tasks:
    - id: task-1
      name: Task with Gates
      objective: Complete task with validation
      success_criteria:
        required_files:
          - src/main.js
        tests_must_pass: npm test
        lint: npm run lint
        typecheck: npm run typecheck
        validation_command: echo "validated"
EOF
}

#######################################
# State Helpers
#######################################

# Create a mock session state file
create_mock_state() {
  local session_id="${1:-test-session}"
  local status="${2:-running}"
  local current_task="${3:-0}"

  mkdir -p "${TEST_TMP}/.claude/task-harness/sessions"

  cat > "${TEST_TMP}/.claude/task-harness/sessions/${session_id}.json" << EOF
{
  "version": "3.0",
  "sessionId": "${session_id}",
  "harnessName": "test-harness",
  "status": "${status}",
  "currentTaskIndex": ${current_task},
  "totalTasks": 3,
  "maxRetries": 2,
  "maxIterations": 20,
  "tasks": [
    {
      "id": "task-1",
      "name": "First Task",
      "status": "pending",
      "retryCount": 0,
      "iteration": 0,
      "completionPromise": "TASK_1_COMPLETE"
    },
    {
      "id": "task-2",
      "name": "Second Task",
      "status": "pending",
      "retryCount": 0,
      "iteration": 0,
      "completionPromise": "TASK_2_COMPLETE"
    },
    {
      "id": "task-3",
      "name": "Third Task",
      "status": "pending",
      "retryCount": 0,
      "iteration": 0,
      "completionPromise": "TASK_3_COMPLETE"
    }
  ]
}
EOF
}

#######################################
# Assertion Helpers
#######################################

# Assert file exists
assert_file_exists() {
  local file="$1"
  [[ -f "$file" ]] || {
    echo "Expected file to exist: $file" >&2
    return 1
  }
}

# Assert file contains string
assert_file_contains() {
  local file="$1"
  local pattern="$2"
  grep -q "$pattern" "$file" || {
    echo "Expected '$file' to contain: $pattern" >&2
    return 1
  }
}

# Assert JSON field equals value
assert_json_field() {
  local file="$1"
  local field="$2"
  local expected="$3"
  local actual
  actual=$(jq -r "$field" "$file")
  [[ "$actual" == "$expected" ]] || {
    echo "Expected $field to be '$expected', got '$actual'" >&2
    return 1
  }
}

# Assert command output contains string
assert_output_contains() {
  local pattern="$1"
  [[ "$output" == *"$pattern"* ]] || {
    echo "Expected output to contain: $pattern" >&2
    echo "Actual output: $output" >&2
    return 1
  }
}

# Assert command succeeded
assert_success() {
  [[ "$status" -eq 0 ]] || {
    echo "Expected success (exit 0), got exit $status" >&2
    echo "Output: $output" >&2
    return 1
  }
}

# Assert command failed
assert_failure() {
  [[ "$status" -ne 0 ]] || {
    echo "Expected failure (exit != 0), got exit $status" >&2
    return 1
  }
}
