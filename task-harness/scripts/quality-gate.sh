#!/bin/bash
# Quality Gate Pipeline (v3.0)
# Standalone script for running comprehensive quality checks
# Can be sourced by stop-hook or run independently

set -uo pipefail

#######################################
# Configuration
#######################################

GATE_TIMEOUT=${GATE_TIMEOUT:-600}      # 10 minute total timeout
LINT_TIMEOUT=${LINT_TIMEOUT:-120}       # 2 minutes
TEST_TIMEOUT=${TEST_TIMEOUT:-300}       # 5 minutes
TYPECHECK_TIMEOUT=${TYPECHECK_TIMEOUT:-180}  # 3 minutes

#######################################
# Logging
#######################################

log_gate() {
  local level=$1
  shift
  local msg="$*"
  local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[$timestamp] [QUALITY-GATE] [$level] $msg" >&2
}

#######################################
# Gate Results Tracking
#######################################

declare -A GATE_RESULTS
declare -A GATE_OUTPUTS
declare -A GATE_DURATIONS

#######################################
# Individual Gate Runners
#######################################

run_gate() {
  local name=$1
  local command=$2
  local timeout=$3
  local workdir=${4:-.}

  log_gate "INFO" "Running gate: $name"
  log_gate "DEBUG" "Command: $command"
  log_gate "DEBUG" "Timeout: ${timeout}s"

  local start_time=$(date +%s)
  local output
  local exit_code

  cd "$workdir" 2>/dev/null || {
    log_gate "ERROR" "Failed to change to directory: $workdir"
    GATE_RESULTS[$name]=1
    GATE_OUTPUTS[$name]="Failed to change directory"
    GATE_DURATIONS[$name]=0
    return 1
  }

  output=$(timeout "$timeout" bash -c "$command" 2>&1) || exit_code=$?
  exit_code=${exit_code:-0}

  local end_time=$(date +%s)
  local duration=$((end_time - start_time))

  GATE_RESULTS[$name]=$exit_code
  GATE_OUTPUTS[$name]="$output"
  GATE_DURATIONS[$name]=$duration

  if [[ $exit_code -eq 0 ]]; then
    log_gate "INFO" "Gate PASSED: $name (${duration}s)"
  elif [[ $exit_code -eq 124 ]]; then
    log_gate "ERROR" "Gate TIMEOUT: $name (exceeded ${timeout}s)"
    GATE_OUTPUTS[$name]="Command timed out after ${timeout}s"
  else
    log_gate "ERROR" "Gate FAILED: $name (exit code: $exit_code, ${duration}s)"
  fi

  return $exit_code
}

#######################################
# File Existence Check
#######################################

check_required_files() {
  local task_index=$1
  local state_file=$2
  local project_root=${3:-.}

  local files=$(jq -r ".tasks[$task_index].success_criteria.required_files // [] | .[]" "$state_file" 2>/dev/null)

  if [[ -z "$files" ]]; then
    log_gate "DEBUG" "No required files specified"
    GATE_RESULTS["required_files"]=0
    GATE_OUTPUTS["required_files"]="No files specified"
    return 0
  fi

  local missing=()
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    if [[ ! -e "$project_root/$file" ]]; then
      missing+=("$file")
    fi
  done <<< "$files"

  if [[ ${#missing[@]} -gt 0 ]]; then
    log_gate "ERROR" "Missing required files: ${missing[*]}"
    GATE_RESULTS["required_files"]=1
    GATE_OUTPUTS["required_files"]="Missing: ${missing[*]}"
    return 1
  fi

  log_gate "INFO" "All required files exist"
  GATE_RESULTS["required_files"]=0
  GATE_OUTPUTS["required_files"]="All files present"
  return 0
}

#######################################
# Pattern Check
#######################################

check_required_changes() {
  local task_index=$1
  local state_file=$2
  local project_root=${3:-.}

  local patterns=$(jq -r ".tasks[$task_index].success_criteria.required_changes // [] | .[]" "$state_file" 2>/dev/null)

  if [[ -z "$patterns" ]]; then
    log_gate "DEBUG" "No required changes specified"
    GATE_RESULTS["required_changes"]=0
    GATE_OUTPUTS["required_changes"]="No patterns specified"
    return 0
  fi

  local missing=()
  while IFS= read -r pattern; do
    [[ -z "$pattern" ]] && continue
    if ! grep -rq "$pattern" "$project_root" \
        --include="*.js" --include="*.ts" --include="*.jsx" --include="*.tsx" \
        --include="*.py" --include="*.rb" --include="*.go" --include="*.java" \
        --include="*.sh" --include="*.yaml" --include="*.yml" --include="*.json" \
        2>/dev/null; then
      missing+=("$pattern")
    fi
  done <<< "$patterns"

  if [[ ${#missing[@]} -gt 0 ]]; then
    log_gate "ERROR" "Missing required patterns: ${missing[*]}"
    GATE_RESULTS["required_changes"]=1
    GATE_OUTPUTS["required_changes"]="Missing: ${missing[*]}"
    return 1
  fi

  log_gate "INFO" "All required patterns found"
  GATE_RESULTS["required_changes"]=0
  GATE_OUTPUTS["required_changes"]="All patterns found"
  return 0
}

#######################################
# Main Quality Gate Runner
#######################################

run_quality_gates() {
  local task_index=$1
  local state_file=$2
  local project_root=${3:-.}

  log_gate "INFO" "=========================================="
  log_gate "INFO" "QUALITY GATE PIPELINE v3.0"
  log_gate "INFO" "=========================================="
  log_gate "INFO" "Task index: $task_index"
  log_gate "INFO" "State file: $state_file"
  log_gate "INFO" "Project root: $project_root"

  local gates_passed=0
  local gates_failed=0
  local gates_skipped=0
  local total_start=$(date +%s)

  # Gate 1: Required Files
  log_gate "INFO" "--- Gate 1/6: Required Files ---"
  if check_required_files "$task_index" "$state_file" "$project_root"; then
    ((gates_passed++))
  else
    ((gates_failed++))
  fi

  # Gate 2: Required Changes
  log_gate "INFO" "--- Gate 2/6: Required Changes ---"
  if check_required_changes "$task_index" "$state_file" "$project_root"; then
    ((gates_passed++))
  else
    ((gates_failed++))
  fi

  # Gate 3: Lint
  log_gate "INFO" "--- Gate 3/6: Lint ---"
  local lint_cmd=$(jq -r ".tasks[$task_index].success_criteria.lint.command // .tasks[$task_index].success_criteria.lint // \"\"" "$state_file" 2>/dev/null)
  if [[ -n "$lint_cmd" && "$lint_cmd" != "null" ]]; then
    local lint_timeout=$(jq -r ".tasks[$task_index].success_criteria.lint.timeout_seconds // $LINT_TIMEOUT" "$state_file" 2>/dev/null)
    if run_gate "lint" "$lint_cmd" "$lint_timeout" "$project_root"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    log_gate "DEBUG" "Lint not configured - skipping"
    GATE_RESULTS["lint"]="skipped"
    ((gates_skipped++))
  fi

  # Gate 4: Type Check
  log_gate "INFO" "--- Gate 4/6: Type Check ---"
  local typecheck_cmd=$(jq -r ".tasks[$task_index].success_criteria.typecheck.command // .tasks[$task_index].success_criteria.typecheck // \"\"" "$state_file" 2>/dev/null)
  if [[ -n "$typecheck_cmd" && "$typecheck_cmd" != "null" ]]; then
    local typecheck_timeout=$(jq -r ".tasks[$task_index].success_criteria.typecheck.timeout_seconds // $TYPECHECK_TIMEOUT" "$state_file" 2>/dev/null)
    if run_gate "typecheck" "$typecheck_cmd" "$typecheck_timeout" "$project_root"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    log_gate "DEBUG" "Typecheck not configured - skipping"
    GATE_RESULTS["typecheck"]="skipped"
    ((gates_skipped++))
  fi

  # Gate 5: Tests
  log_gate "INFO" "--- Gate 5/6: Tests ---"
  local test_config=$(jq -r ".tasks[$task_index].success_criteria.tests_must_pass // \"\"" "$state_file" 2>/dev/null)
  local test_cmd=""
  local test_timeout=$TEST_TIMEOUT

  if [[ -n "$test_config" && "$test_config" != "null" ]]; then
    if echo "$test_config" | jq -e 'type == "object"' &>/dev/null; then
      test_cmd=$(echo "$test_config" | jq -r '.command // ""')
      test_timeout=$(echo "$test_config" | jq -r ".timeout_seconds // $TEST_TIMEOUT")
    else
      test_cmd="$test_config"
    fi
  fi

  if [[ -n "$test_cmd" && "$test_cmd" != "null" ]]; then
    if run_gate "tests" "$test_cmd" "$test_timeout" "$project_root"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    log_gate "DEBUG" "Tests not configured - skipping"
    GATE_RESULTS["tests"]="skipped"
    ((gates_skipped++))
  fi

  # Gate 6: Custom Validation Command
  log_gate "INFO" "--- Gate 6/6: Validation Command ---"
  local validation_cmd=$(jq -r ".tasks[$task_index].validation.command // \"\"" "$state_file" 2>/dev/null)
  if [[ -n "$validation_cmd" && "$validation_cmd" != "null" && "$validation_cmd" != "true" ]]; then
    if run_gate "validation" "$validation_cmd" 120 "$project_root"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    log_gate "DEBUG" "Validation command not configured - skipping"
    GATE_RESULTS["validation"]="skipped"
    ((gates_skipped++))
  fi

  local total_end=$(date +%s)
  local total_duration=$((total_end - total_start))

  # Print Summary
  echo ""
  echo "=========================================="
  echo "QUALITY GATE SUMMARY"
  echo "=========================================="
  echo "Passed:  $gates_passed"
  echo "Failed:  $gates_failed"
  echo "Skipped: $gates_skipped"
  echo "Duration: ${total_duration}s"
  echo "=========================================="

  if [[ $gates_failed -gt 0 ]]; then
    echo ""
    echo "FAILED GATES:"
    for gate in "${!GATE_RESULTS[@]}"; do
      local result="${GATE_RESULTS[$gate]}"
      if [[ "$result" != "0" && "$result" != "skipped" ]]; then
        echo "  - $gate"
        echo "    Exit code: $result"
        echo "    Output: ${GATE_OUTPUTS[$gate]:0:300}..."
      fi
    done
    echo ""
    return 1
  fi

  echo ""
  echo "ALL GATES PASSED!"
  return 0
}

#######################################
# Standalone Mode
#######################################

usage() {
  cat <<EOF
Usage: $0 <session-id> <task-index> [project-root]

Quality Gate Pipeline for Task Harness v3.0

Arguments:
  session-id    The harness session ID
  task-index    0-based index of the current task
  project-root  Optional: project root directory (default: current dir)

Environment Variables:
  GATE_TIMEOUT      Total timeout in seconds (default: 600)
  LINT_TIMEOUT      Lint timeout in seconds (default: 120)
  TEST_TIMEOUT      Test timeout in seconds (default: 300)
  TYPECHECK_TIMEOUT Typecheck timeout in seconds (default: 180)

Example:
  $0 1234567890-12345 0
  $0 1234567890-12345 2 /path/to/project
EOF
  exit 1
}

# Run if executed directly (not sourced)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  SESSION_ID="${1:-}"
  TASK_INDEX="${2:-}"
  PROJECT_ROOT="${3:-.}"

  if [[ -z "$SESSION_ID" ]] || [[ -z "$TASK_INDEX" ]]; then
    usage
  fi

  # Validate task index is a number
  if ! [[ "$TASK_INDEX" =~ ^[0-9]+$ ]]; then
    echo "ERROR: Task index must be a number: $TASK_INDEX" >&2
    exit 1
  fi

  # Find state file
  HARNESS_DIR=".claude/task-harness"
  STATE_FILE="$HARNESS_DIR/sessions/${SESSION_ID}.json"

  if [[ ! -f "$STATE_FILE" ]]; then
    echo "ERROR: Session state file not found: $STATE_FILE" >&2
    exit 1
  fi

  # Run quality gates
  run_quality_gates "$TASK_INDEX" "$STATE_FILE" "$PROJECT_ROOT"
  exit $?
fi
