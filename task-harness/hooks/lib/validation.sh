#!/bin/bash
# Task Harness - Validation Module
# Provides validation functions for quality gates

# Source logging if not already loaded
[[ -z "${LOG_LEVELS[INFO]+x}" ]] && source "${BASH_SOURCE%/*}/logging.sh"

#######################################
# Validation Error Storage
#######################################

# Store a validation error in the session state
# Usage: store_validation_error <task_index> <check_type> <message>
store_validation_error() {
  local task_index=$1
  local check_type=$2
  local message=$3
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  local state_file="${HARNESS_STATE_FILE}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  log_debug "Storing validation error: $check_type - $message"

  local tmp_file="${state_file}.tmp"
  jq --arg type "$check_type" \
     --arg msg "$message" \
     --arg ts "$timestamp" \
     ".tasks[$task_index].validationErrors = ((.tasks[$task_index].validationErrors // []) + [{
       type: \$type,
       message: \$msg,
       timestamp: \$ts
     }])" "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true
}

# Store a validation summary
# Usage: store_validation_summary <task_index> <passed> <failed_checks>
store_validation_summary() {
  local task_index=$1
  local passed=$2
  local failed_checks=$3
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
  local state_file="${HARNESS_STATE_FILE}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1

  log_debug "Storing validation summary: passed=$passed, failed=$failed_checks"

  local tmp_file="${state_file}.tmp"
  jq --argjson passed "$passed" \
     --arg failed "$failed_checks" \
     --arg ts "$timestamp" \
     ".tasks[$task_index].lastValidationSummary = {
       passed: \$passed,
       failedChecks: \$failed,
       timestamp: \$ts,
       checksRun: [\"required_files\", \"required_changes\", \"tests_must_pass\", \"lint\", \"typecheck\", \"validation_command\"]
     }" "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true
}

#######################################
# Individual Validators
#######################################

# Validate required files exist
# Usage: validate_required_files <task_index>
validate_required_files() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"

  local files=$(jq -r ".tasks[$task_index].success_criteria.required_files // [] | .[]" "$state_file" 2>/dev/null)

  if [[ -z "$files" ]]; then
    log_debug "No required files specified"
    return 0
  fi

  local missing=()
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    local full_path="$project_root/$file"

    if [[ -e "$full_path" ]]; then
      log_debug "Required file exists: $file"
    else
      missing+=("$file")
      log_error "Required file missing: $file"
    fi
  done <<< "$files"

  if [[ ${#missing[@]} -gt 0 ]]; then
    store_validation_error "$task_index" "required_files" "Missing files: ${missing[*]}"
    return 1
  fi

  log_info "All required files exist"
  return 0
}

# Validate required changes are present
# Usage: validate_required_changes <task_index>
validate_required_changes() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"

  local patterns=$(jq -r ".tasks[$task_index].success_criteria.required_changes // [] | .[]" "$state_file" 2>/dev/null)

  if [[ -z "$patterns" ]]; then
    log_debug "No required changes specified"
    return 0
  fi

  local missing=()
  while IFS= read -r pattern; do
    [[ -z "$pattern" ]] && continue

    if grep -rq "$pattern" "$project_root" \
        --include="*.js" --include="*.ts" --include="*.jsx" --include="*.tsx" \
        --include="*.py" --include="*.rb" --include="*.go" --include="*.java" \
        --include="*.sh" --include="*.yaml" --include="*.yml" --include="*.json" \
        2>/dev/null; then
      log_debug "Required change pattern found: $pattern"
    else
      missing+=("$pattern")
      log_error "Required change pattern not found: $pattern"
    fi
  done <<< "$patterns"

  if [[ ${#missing[@]} -gt 0 ]]; then
    store_validation_error "$task_index" "required_changes" "Missing patterns: ${missing[*]}"
    return 1
  fi

  log_info "All required change patterns found"
  return 0
}

# Validate tests pass
# Usage: validate_tests_must_pass <task_index>
validate_tests_must_pass() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"
  local default_timeout=${TEST_TIMEOUT:-300}

  local test_config=$(jq -r ".tasks[$task_index].success_criteria.tests_must_pass // \"\"" "$state_file" 2>/dev/null)

  if [[ -z "$test_config" || "$test_config" == "null" ]]; then
    log_debug "No tests_must_pass specified"
    return 0
  fi

  local test_cmd=""
  local test_timeout=$default_timeout

  if echo "$test_config" | jq -e 'type == "object"' &>/dev/null; then
    test_cmd=$(echo "$test_config" | jq -r '.command // ""')
    test_timeout=$(echo "$test_config" | jq -r ".timeout_seconds // $default_timeout")
  else
    test_cmd="$test_config"
  fi

  if [[ -z "$test_cmd" || "$test_cmd" == "null" ]]; then
    log_debug "No test command specified"
    return 0
  fi

  log_info "Running tests: $test_cmd (timeout: ${test_timeout}s)"

  local output exit_code
  cd "$project_root" 2>/dev/null || true
  output=$(timeout "$test_timeout" bash -c "$test_cmd" 2>&1) || exit_code=$?
  exit_code=${exit_code:-0}

  if [[ $exit_code -eq 124 ]]; then
    log_error "Tests timed out after ${test_timeout}s"
    store_validation_error "$task_index" "tests_must_pass" "Tests timed out after ${test_timeout}s"
    return 1
  elif [[ $exit_code -ne 0 ]]; then
    log_error "Tests failed with exit code: $exit_code"
    store_validation_error "$task_index" "tests_must_pass" "Tests failed (exit code $exit_code): ${output:0:500}"
    return 1
  fi

  log_info "Tests passed"
  return 0
}

# Validate lint passes
# Usage: validate_lint <task_index>
validate_lint() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"
  local default_timeout=${LINT_TIMEOUT:-120}

  local lint_config=$(jq -r ".tasks[$task_index].success_criteria.lint // \"\"" "$state_file" 2>/dev/null)

  if [[ -z "$lint_config" || "$lint_config" == "null" ]]; then
    log_debug "No lint check specified"
    return 0
  fi

  local lint_cmd="" lint_timeout=$default_timeout

  if echo "$lint_config" | jq -e 'type == "object"' &>/dev/null; then
    lint_cmd=$(echo "$lint_config" | jq -r '.command // ""')
    lint_timeout=$(echo "$lint_config" | jq -r ".timeout_seconds // $default_timeout")
  else
    lint_cmd="$lint_config"
  fi

  if [[ -z "$lint_cmd" || "$lint_cmd" == "null" ]]; then
    log_debug "No lint command specified"
    return 0
  fi

  log_info "Running lint: $lint_cmd (timeout: ${lint_timeout}s)"

  local output exit_code
  cd "$project_root" 2>/dev/null || true
  output=$(timeout "$lint_timeout" bash -c "$lint_cmd" 2>&1) || exit_code=$?
  exit_code=${exit_code:-0}

  if [[ $exit_code -eq 124 ]]; then
    log_error "Lint timed out after ${lint_timeout}s"
    store_validation_error "$task_index" "lint" "Lint timed out after ${lint_timeout}s"
    return 1
  elif [[ $exit_code -ne 0 ]]; then
    log_error "Lint failed with exit code: $exit_code"
    store_validation_error "$task_index" "lint" "Lint failed (exit code $exit_code): ${output:0:500}"
    return 1
  fi

  log_info "Lint passed"
  return 0
}

# Validate type check passes
# Usage: validate_types <task_index>
validate_types() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"
  local default_timeout=${TYPECHECK_TIMEOUT:-180}

  local typecheck_config=$(jq -r ".tasks[$task_index].success_criteria.typecheck // \"\"" "$state_file" 2>/dev/null)

  if [[ -z "$typecheck_config" || "$typecheck_config" == "null" ]]; then
    log_debug "No typecheck specified"
    return 0
  fi

  local typecheck_cmd="" typecheck_timeout=$default_timeout

  if echo "$typecheck_config" | jq -e 'type == "object"' &>/dev/null; then
    typecheck_cmd=$(echo "$typecheck_config" | jq -r '.command // ""')
    typecheck_timeout=$(echo "$typecheck_config" | jq -r ".timeout_seconds // $default_timeout")
  else
    typecheck_cmd="$typecheck_config"
  fi

  if [[ -z "$typecheck_cmd" || "$typecheck_cmd" == "null" ]]; then
    log_debug "No typecheck command specified"
    return 0
  fi

  log_info "Running typecheck: $typecheck_cmd (timeout: ${typecheck_timeout}s)"

  local output exit_code
  cd "$project_root" 2>/dev/null || true
  output=$(timeout "$typecheck_timeout" bash -c "$typecheck_cmd" 2>&1) || exit_code=$?
  exit_code=${exit_code:-0}

  if [[ $exit_code -eq 124 ]]; then
    log_error "Typecheck timed out after ${typecheck_timeout}s"
    store_validation_error "$task_index" "typecheck" "Typecheck timed out after ${typecheck_timeout}s"
    return 1
  elif [[ $exit_code -ne 0 ]]; then
    log_error "Typecheck failed with exit code: $exit_code"
    store_validation_error "$task_index" "typecheck" "Typecheck failed (exit code $exit_code): ${output:0:500}"
    return 1
  fi

  log_info "Typecheck passed"
  return 0
}

# Run custom validation command
# Usage: run_validation_command <task_index>
run_validation_command() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local project_root="${HARNESS_PROJECT_ROOT:-.}"

  local validation_cmd=$(jq -r ".tasks[$task_index].validation.command // \"true\"" "$state_file")

  if [[ "$validation_cmd" == "true" || "$validation_cmd" == "null" || -z "$validation_cmd" ]]; then
    return 0
  fi

  log_info "Running validation command: $validation_cmd"

  local output exit_code
  cd "$project_root" 2>/dev/null || true
  output=$(eval "$validation_cmd" 2>&1) || exit_code=$?
  exit_code=${exit_code:-0}

  log_info "Validation command exit code: $exit_code"

  if [[ $exit_code -ne 0 ]]; then
    store_validation_error "$task_index" "validation_command" "Validation command failed (exit code $exit_code): ${output:0:500}"
  fi

  return $exit_code
}

#######################################
# Main Validation Pipeline
#######################################

# Run all validation checks
# Usage: run_validation <task_index>
# Returns: 0 if all pass, 1 if any fail
run_validation() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"

  log_header "VALIDATION PIPELINE v3.0"

  # Clear previous validation errors
  local tmp_file="${state_file}.tmp"
  jq ".tasks[$task_index].validationErrors = []" "$state_file" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$state_file" 2>/dev/null || true

  local all_passed=true
  local errors=()

  log_step 1 6 "Checking required files"
  if ! validate_required_files "$task_index"; then
    all_passed=false
    errors+=("required_files")
  fi

  log_step 2 6 "Checking required changes"
  if ! validate_required_changes "$task_index"; then
    all_passed=false
    errors+=("required_changes")
  fi

  log_step 3 6 "Running tests"
  if ! validate_tests_must_pass "$task_index"; then
    all_passed=false
    errors+=("tests_must_pass")
  fi

  log_step 4 6 "Running lint"
  if ! validate_lint "$task_index"; then
    all_passed=false
    errors+=("lint")
  fi

  log_step 5 6 "Running typecheck"
  if ! validate_types "$task_index"; then
    all_passed=false
    errors+=("typecheck")
  fi

  log_step 6 6 "Running validation command"
  if ! run_validation_command "$task_index"; then
    all_passed=false
    errors+=("validation_command")
  fi

  if [[ "$all_passed" == "true" ]]; then
    store_validation_summary "$task_index" "true" ""
    log_header "VALIDATION PASSED"
    return 0
  else
    local failed_list="${errors[*]}"
    store_validation_summary "$task_index" "false" "$failed_list"
    log_header "VALIDATION FAILED"
    log_error "Failed checks: $failed_list"
    return 1
  fi
}
