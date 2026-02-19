# Task Harness Plugin v3.0 Upgrade Plan

## Executive Summary

This document outlines a comprehensive upgrade plan for the Task Harness plugin, focusing on **validation rigor**, **error detection**, and **quality gates** to ensure tasks are truly complete before advancing. The upgrade addresses critical gaps identified in the current v2.1 implementation.

**Target Version:** 3.0.0
**Codename:** "Quality Gates"
**Primary Focus:** Validation & Review Process Improvements

---

## Table of Contents

1. [Current State Analysis](#1-current-state-analysis)
2. [Upgrade Objectives](#2-upgrade-objectives)
3. [Phase 1: Critical Validation Fixes](#phase-1-critical-validation-fixes)
4. [Phase 2: Quality Gate Framework](#phase-2-quality-gate-framework)
5. [Phase 3: Enhanced Error Detection](#phase-3-enhanced-error-detection)
6. [Phase 4: Code Quality Integration](#phase-4-code-quality-integration)
7. [Phase 5: Observability & Debugging](#phase-5-observability--debugging)
8. [Phase 6: Safety & Security](#phase-6-safety--security)
9. [Phase 7: Documentation & Testing](#phase-7-documentation--testing)
10. [Implementation Schedule](#implementation-schedule)
11. [Migration Guide](#migration-guide)
12. [Risk Assessment](#risk-assessment)

---

## 1. Current State Analysis

### What Works Well
- Dynamic planning model (objectives over prescriptive steps)
- Ralph-loop integration for iteration
- Session state management with JSON
- Promise-based completion detection
- Auto-commit on task completion
- Context inheritance between tasks
- Parallel task group support

### Critical Gaps (Validation & Review)

| Gap | Severity | Impact |
|-----|----------|--------|
| `required_files` not validated | Critical | Tasks complete without required outputs |
| `required_changes` not validated | Critical | Code patterns not verified |
| `tests_must_pass` not executed | Critical | Tests ignored before advancing |
| No lint/typecheck integration | High | Code quality issues slip through |
| No dependency graph validation | High | Circular deps cause hangs |
| Command injection in eval | High | Security vulnerability |
| No state file locking | Medium | Parallel corruption possible |
| Template variables not implemented | Medium | Advertised feature missing |
| Validation results not linked | Low | Debugging difficulty |

---

## 2. Upgrade Objectives

### Primary Goals
1. **Zero False Positives** - Tasks only marked complete when ALL criteria verified
2. **Fail Fast** - Catch errors immediately, not after downstream tasks fail
3. **Comprehensive Validation** - Files, patterns, tests, lint, types all checked
4. **Safe Execution** - No command injection, proper sandboxing
5. **Observable** - Clear logging, metrics, debugging support

### Success Metrics
- 100% of `success_criteria` fields actively validated
- All validation commands executed in sandbox
- Validation failures include actionable error messages
- State files use atomic writes with locking
- Full audit trail of all validation attempts

---

## Phase 1: Critical Validation Fixes

### 1.1 Implement Success Criteria Validation

**Location:** `hooks/task-harness-stop-hook.sh`

**New Functions to Add:**

```bash
#######################################
# SUCCESS CRITERIA VALIDATION
#######################################

validate_required_files() {
  local task_index=$1
  local files=$(jq -r ".tasks[$task_index].success_criteria.required_files // [] | .[]" "$HARNESS_STATE" 2>/dev/null)

  if [[ -z "$files" ]]; then
    log "DEBUG" "No required files specified"
    return 0
  fi

  local missing=()
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    local full_path="$PROJECT_ROOT/$file"

    if [[ ! -e "$full_path" ]]; then
      missing+=("$file")
      log "ERROR" "Required file missing: $file"
    else
      log "DEBUG" "Required file exists: $file"
    fi
  done <<< "$files"

  if [[ ${#missing[@]} -gt 0 ]]; then
    store_validation_error "$task_index" "required_files" "Missing files: ${missing[*]}"
    return 1
  fi

  return 0
}

validate_required_changes() {
  local task_index=$1
  local patterns=$(jq -r ".tasks[$task_index].success_criteria.required_changes // [] | .[]" "$HARNESS_STATE" 2>/dev/null)

  if [[ -z "$patterns" ]]; then
    log "DEBUG" "No required changes specified"
    return 0
  fi

  local missing=()
  while IFS= read -r pattern; do
    [[ -z "$pattern" ]] && continue

    # Search for pattern in project
    if ! grep -rq "$pattern" "$PROJECT_ROOT" --include="*.js" --include="*.ts" --include="*.py" --include="*.rb" --include="*.go" 2>/dev/null; then
      missing+=("$pattern")
      log "ERROR" "Required change pattern not found: $pattern"
    else
      log "DEBUG" "Required change pattern found: $pattern"
    fi
  done <<< "$patterns"

  if [[ ${#missing[@]} -gt 0 ]]; then
    store_validation_error "$task_index" "required_changes" "Missing patterns: ${missing[*]}"
    return 1
  fi

  return 0
}

validate_tests_must_pass() {
  local task_index=$1
  local test_cmd=$(jq -r ".tasks[$task_index].success_criteria.tests_must_pass.command // .tasks[$task_index].success_criteria.tests_must_pass // \"\"" "$HARNESS_STATE" 2>/dev/null)

  if [[ -z "$test_cmd" || "$test_cmd" == "null" ]]; then
    log "DEBUG" "No tests_must_pass specified"
    return 0
  fi

  log "INFO" "Running tests: $test_cmd"

  local output
  local exit_code

  cd "$PROJECT_ROOT" 2>/dev/null || true
  output=$(timeout 300 bash -c "$test_cmd" 2>&1) || exit_code=$?
  exit_code=${exit_code:-0}

  # Store test results
  store_test_result "$task_index" "$test_cmd" "$exit_code" "$output"

  if [[ $exit_code -ne 0 ]]; then
    log "ERROR" "Tests failed with exit code: $exit_code"
    store_validation_error "$task_index" "tests_must_pass" "Tests failed: $output"
    return 1
  fi

  log "INFO" "Tests passed"
  return 0
}
```

**Modified `run_validation()` Function:**

```bash
run_validation() {
  local task_index=$1
  local validation_type=$(jq -r ".tasks[$task_index].validation.type // \"promise\"" "$HARNESS_STATE")

  log "INFO" "Running comprehensive validation (type: $validation_type)"

  local all_passed=true
  local errors=()

  # Step 1: Validate required files exist
  if ! validate_required_files "$task_index"; then
    all_passed=false
    errors+=("required_files")
  fi

  # Step 2: Validate required changes are present
  if ! validate_required_changes "$task_index"; then
    all_passed=false
    errors+=("required_changes")
  fi

  # Step 3: Run tests if specified
  if ! validate_tests_must_pass "$task_index"; then
    all_passed=false
    errors+=("tests_must_pass")
  fi

  # Step 4: Run lint check if specified (NEW)
  if ! validate_lint "$task_index"; then
    all_passed=false
    errors+=("lint")
  fi

  # Step 5: Run type check if specified (NEW)
  if ! validate_types "$task_index"; then
    all_passed=false
    errors+=("typecheck")
  fi

  # Step 6: Run custom validation command
  if ! run_validation_command "$task_index"; then
    all_passed=false
    errors+=("validation_command")
  fi

  # Store comprehensive validation result
  store_validation_summary "$task_index" "$all_passed" "${errors[*]}"

  if [[ "$all_passed" == "true" ]]; then
    log "INFO" "All validation checks passed"
    return 0
  else
    log "ERROR" "Validation failed: ${errors[*]}"
    return 1
  fi
}
```

### 1.2 Add Validation Result Storage

**New Helper Functions:**

```bash
store_validation_error() {
  local task_index=$1
  local check_type=$2
  local message=$3
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  # Escape for JSON
  message=$(echo "$message" | jq -Rs '.' | sed 's/^"//;s/"$//')

  local tmp_file="${HARNESS_STATE}.tmp"
  jq ".tasks[$task_index].validationErrors += [{
    type: \"$check_type\",
    message: \"$message\",
    timestamp: \"$timestamp\"
  }]" "$HARNESS_STATE" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$HARNESS_STATE" 2>/dev/null || true
}

store_validation_summary() {
  local task_index=$1
  local passed=$2
  local failed_checks=$3
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  local tmp_file="${HARNESS_STATE}.tmp"
  jq ".tasks[$task_index].lastValidationSummary = {
    passed: $passed,
    failedChecks: \"$failed_checks\",
    timestamp: \"$timestamp\",
    checksRun: [\"required_files\", \"required_changes\", \"tests_must_pass\", \"lint\", \"typecheck\", \"validation_command\"]
  }" "$HARNESS_STATE" > "$tmp_file" 2>/dev/null
  mv "$tmp_file" "$HARNESS_STATE" 2>/dev/null || true
}

store_test_result() {
  local task_index=$1
  local command=$2
  local exit_code=$3
  local output=$4
  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

  local result_file="${HARNESS_DIR}/validation/task-${task_index}-tests-${timestamp//[:-]/}.json"

  jq -n \
    --arg cmd "$command" \
    --arg output "$output" \
    --argjson code "$exit_code" \
    '{
      type: "tests_must_pass",
      command: $cmd,
      exitCode: $code,
      output: $output,
      timestamp: (now | todate),
      passed: ($code == 0)
    }' > "$result_file" 2>/dev/null || true
}
```

### 1.3 Update YAML Schema for New Fields

**Add to `success_criteria` in schema:**

```yaml
success_criteria:
  required_files: array<string>      # Files that must exist (VALIDATED)
  required_changes: array<string>    # Patterns that must be present (VALIDATED)
  validation_command: string         # Custom validation (VALIDATED)
  tests_must_pass:                   # Test execution (VALIDATED)
    command: string
    timeout_seconds: number          # NEW: Default 300
  lint:                              # NEW: Lint configuration
    command: string                  # e.g., "npm run lint"
    timeout_seconds: number          # Default 120
    fail_on_warning: boolean         # Default false
  typecheck:                         # NEW: Type check configuration
    command: string                  # e.g., "npm run tsc --noEmit"
    timeout_seconds: number          # Default 180
```

**Files to Modify:**
- `docs/yaml-schema.md` - Add new fields documentation
- `scripts/setup-task-harness.sh` - Parse new fields into state
- `hooks/task-harness-stop-hook.sh` - Implement validation

---

## Phase 2: Quality Gate Framework

### 2.1 Create Quality Gate Pipeline

**New File:** `scripts/quality-gate.sh`

```bash
#!/bin/bash
# Quality Gate Pipeline
# Runs all quality checks in sequence with proper error aggregation

set -uo pipefail

#######################################
# CONFIGURATION
#######################################

GATE_TIMEOUT=${GATE_TIMEOUT:-600}  # 10 minute total timeout
LINT_TIMEOUT=${LINT_TIMEOUT:-120}
TEST_TIMEOUT=${TEST_TIMEOUT:-300}
TYPECHECK_TIMEOUT=${TYPECHECK_TIMEOUT:-180}

#######################################
# QUALITY CHECKS
#######################################

declare -A GATE_RESULTS
declare -A GATE_OUTPUTS

run_gate() {
  local name=$1
  local command=$2
  local timeout=$3

  log "INFO" "Running gate: $name"

  local start_time=$(date +%s)
  local output
  local exit_code

  output=$(timeout "$timeout" bash -c "$command" 2>&1) || exit_code=$?
  exit_code=${exit_code:-0}

  local end_time=$(date +%s)
  local duration=$((end_time - start_time))

  GATE_RESULTS[$name]=$exit_code
  GATE_OUTPUTS[$name]="$output"

  if [[ $exit_code -eq 0 ]]; then
    log "INFO" "Gate PASSED: $name (${duration}s)"
  elif [[ $exit_code -eq 124 ]]; then
    log "ERROR" "Gate TIMEOUT: $name (exceeded ${timeout}s)"
  else
    log "ERROR" "Gate FAILED: $name (exit code: $exit_code, ${duration}s)"
  fi

  return $exit_code
}

run_quality_gates() {
  local task_index=$1
  local state_file=$2

  local gates_passed=0
  local gates_failed=0
  local gates_skipped=0

  # Gate 1: Required Files
  local required_files=$(jq -r ".tasks[$task_index].success_criteria.required_files // []" "$state_file")
  if [[ "$required_files" != "[]" ]]; then
    if check_required_files "$task_index" "$state_file"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    ((gates_skipped++))
  fi

  # Gate 2: Required Changes
  local required_changes=$(jq -r ".tasks[$task_index].success_criteria.required_changes // []" "$state_file")
  if [[ "$required_changes" != "[]" ]]; then
    if check_required_changes "$task_index" "$state_file"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    ((gates_skipped++))
  fi

  # Gate 3: Lint
  local lint_cmd=$(jq -r ".tasks[$task_index].success_criteria.lint.command // \"\"" "$state_file")
  if [[ -n "$lint_cmd" && "$lint_cmd" != "null" ]]; then
    local lint_timeout=$(jq -r ".tasks[$task_index].success_criteria.lint.timeout_seconds // $LINT_TIMEOUT" "$state_file")
    if run_gate "lint" "$lint_cmd" "$lint_timeout"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    ((gates_skipped++))
  fi

  # Gate 4: Type Check
  local typecheck_cmd=$(jq -r ".tasks[$task_index].success_criteria.typecheck.command // \"\"" "$state_file")
  if [[ -n "$typecheck_cmd" && "$typecheck_cmd" != "null" ]]; then
    local typecheck_timeout=$(jq -r ".tasks[$task_index].success_criteria.typecheck.timeout_seconds // $TYPECHECK_TIMEOUT" "$state_file")
    if run_gate "typecheck" "$typecheck_cmd" "$typecheck_timeout"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    ((gates_skipped++))
  fi

  # Gate 5: Tests
  local test_cmd=$(jq -r ".tasks[$task_index].success_criteria.tests_must_pass.command // .tasks[$task_index].success_criteria.tests_must_pass // \"\"" "$state_file")
  if [[ -n "$test_cmd" && "$test_cmd" != "null" ]]; then
    local test_timeout=$(jq -r ".tasks[$task_index].success_criteria.tests_must_pass.timeout_seconds // $TEST_TIMEOUT" "$state_file")
    if run_gate "tests" "$test_cmd" "$test_timeout"; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    ((gates_skipped++))
  fi

  # Gate 6: Custom Validation
  local validation_cmd=$(jq -r ".tasks[$task_index].validation.command // \"\"" "$state_file")
  if [[ -n "$validation_cmd" && "$validation_cmd" != "null" && "$validation_cmd" != "true" ]]; then
    if run_gate "validation" "$validation_cmd" 120; then
      ((gates_passed++))
    else
      ((gates_failed++))
    fi
  else
    ((gates_skipped++))
  fi

  # Summary
  echo ""
  echo "=========================================="
  echo "QUALITY GATE SUMMARY"
  echo "=========================================="
  echo "Passed:  $gates_passed"
  echo "Failed:  $gates_failed"
  echo "Skipped: $gates_skipped"
  echo "=========================================="

  if [[ $gates_failed -gt 0 ]]; then
    echo ""
    echo "FAILED GATES:"
    for gate in "${!GATE_RESULTS[@]}"; do
      if [[ ${GATE_RESULTS[$gate]} -ne 0 ]]; then
        echo "  - $gate (exit code: ${GATE_RESULTS[$gate]})"
        echo "    Output: ${GATE_OUTPUTS[$gate]:0:500}..."
      fi
    done
    return 1
  fi

  return 0
}
```

### 2.2 Add Gate Configuration to YAML Schema

**New `quality_gates` Section:**

```yaml
harness:
  global_config:
    quality_gates:
      enabled: true                    # Master switch
      fail_fast: false                 # Stop on first failure
      timeout_seconds: 600             # Total gate timeout
      gates:
        - name: "lint"
          enabled: true
          required: true               # Failure blocks task completion
          timeout_seconds: 120
        - name: "typecheck"
          enabled: true
          required: true
          timeout_seconds: 180
        - name: "tests"
          enabled: true
          required: true
          timeout_seconds: 300
        - name: "security_scan"
          enabled: false               # Optional gate
          required: false
          command: "npm audit --audit-level=high"
          timeout_seconds: 60
```

### 2.3 Pre-Built Gate Profiles

**New File:** `docs/gate-profiles.md`

```markdown
# Quality Gate Profiles

## Strict Profile (Recommended for Production)
All gates required, fail fast enabled.

## Standard Profile (Default)
Lint and typecheck required, tests recommended.

## Quick Profile (Development)
Only validation command, no lint/typecheck.

## Custom Profile
Define your own gate configuration.
```

---

## Phase 3: Enhanced Error Detection

### 3.1 Structured Error Reporting

**New File:** `scripts/error-reporter.sh`

```bash
#!/bin/bash
# Structured Error Reporter
# Generates actionable error reports for validation failures

generate_error_report() {
  local task_index=$1
  local state_file=$2
  local output_file=$3

  local task_name=$(jq -r ".tasks[$task_index].name" "$state_file")
  local errors=$(jq -r ".tasks[$task_index].validationErrors // []" "$state_file")
  local last_summary=$(jq -r ".tasks[$task_index].lastValidationSummary // {}" "$state_file")

  cat > "$output_file" << EOF
# Validation Error Report
## Task: $task_name (Index: $task_index)
## Generated: $(date -u +"%Y-%m-%dT%H:%M:%SZ")

### Summary
- **Status**: FAILED
- **Failed Checks**: $(echo "$last_summary" | jq -r '.failedChecks // "unknown"')
- **Timestamp**: $(echo "$last_summary" | jq -r '.timestamp // "unknown"')

### Errors

$(echo "$errors" | jq -r '.[] | "#### \(.type)\n- **Message**: \(.message)\n- **Time**: \(.timestamp)\n"')

### Suggested Actions

$(generate_suggestions "$errors")

### How to Fix

1. Review the errors above
2. Make the necessary code changes
3. Run validation manually: \`./scripts/validate-task.sh $SESSION_ID $task_index\`
4. Resume the harness: \`/task-harness:resume $SESSION_ID\`
EOF
}

generate_suggestions() {
  local errors=$1

  echo "$errors" | jq -r '.[] | .type' | while read -r error_type; do
    case "$error_type" in
      "required_files")
        echo "- **Missing Files**: Create the required files listed above"
        ;;
      "required_changes")
        echo "- **Missing Patterns**: Implement the code patterns that validation expects"
        ;;
      "tests_must_pass")
        echo "- **Test Failures**: Fix failing tests before continuing"
        echo "  - Run tests locally: \`npm test\` or equivalent"
        echo "  - Check test output for specific failures"
        ;;
      "lint")
        echo "- **Lint Errors**: Fix linting issues"
        echo "  - Run linter: \`npm run lint\` or equivalent"
        echo "  - Consider \`npm run lint:fix\` for auto-fixable issues"
        ;;
      "typecheck")
        echo "- **Type Errors**: Fix TypeScript/type errors"
        echo "  - Run type check: \`npm run tsc --noEmit\`"
        echo "  - Review error locations and fix type mismatches"
        ;;
      *)
        echo "- **$error_type**: Review the error message and address the issue"
        ;;
    esac
  done
}
```

### 3.2 Error Context Injection for Retries

**Enhanced `inject_retry_prompt()` in stop-hook:**

```bash
inject_retry_prompt() {
  local task_index=$1

  local task_name=$(jq -r ".tasks[$task_index].name // \"Task $task_index\"" "$HARNESS_STATE")
  local task_objective=$(jq -r ".tasks[$task_index].objective // \"Complete this task\"" "$HARNESS_STATE")
  local completion_promise=$(jq -r ".tasks[$task_index].completionPromise // \"TASK_COMPLETE\"" "$HARNESS_STATE")
  local retry_count=$(jq -r ".tasks[$task_index].retryCount // 0" "$HARNESS_STATE")
  local max_retries=$(jq -r '.maxRetries // 2' "$HARNESS_STATE")

  # Get ALL validation errors (not just last)
  local validation_errors=$(jq -r ".tasks[$task_index].validationErrors // []" "$HARNESS_STATE")
  local last_summary=$(jq -r ".tasks[$task_index].lastValidationSummary // {}" "$HARNESS_STATE")
  local failed_checks=$(echo "$last_summary" | jq -r '.failedChecks // "unknown"')

  # Format errors for prompt
  local error_details=""
  while IFS= read -r error; do
    [[ -z "$error" || "$error" == "null" ]] && continue
    local type=$(echo "$error" | jq -r '.type')
    local message=$(echo "$error" | jq -r '.message')
    error_details+="
### $type
\`\`\`
$message
\`\`\`
"
  done <<< "$(echo "$validation_errors" | jq -c '.[]')"

  if [[ -f "$RALPH_STATE" ]]; then
    local retry_prompt="# Task Harness: $task_name (RETRY $retry_count/$max_retries)

## VALIDATION FAILED

The following quality gates did not pass: **$failed_checks**

$error_details

---

## Required Actions

1. **Analyze each failure** - Read the error messages carefully
2. **Fix the root cause** - Don't just suppress errors
3. **Verify locally** - Run the failing commands before completing
4. **Test thoroughly** - Ensure your fixes don't break other things

---

## Original Objective

$task_objective

---

## Success Criteria (Must ALL Pass)

$(jq -r ".tasks[$task_index].success_criteria | to_entries | map(\"- **\(.key)**: \(.value | if type == \"array\" then join(\", \") else tostring end)\") | join(\"\n\")" "$HARNESS_STATE")

---

## Completion Instructions

When ALL quality gates pass, output exactly:
\`\`\`
<promise>$completion_promise</promise>
\`\`\`

If you are blocked and cannot proceed, output:
\`\`\`
<promise>BLOCKED</promise>
\`\`\`"

    echo "$retry_prompt" > "$RALPH_STATE" 2>/dev/null || true
    log "INFO" "Injected detailed retry prompt for task: $task_name (retry $retry_count)"
  fi
}
```

### 3.3 Dependency Graph Validation

**Add to `setup-task-harness.sh`:**

```bash
validate_dependency_graph() {
  local tasks_json="$1"

  echo "Validating dependency graph..." >&2

  # Extract all task IDs
  local task_ids=$(echo "$tasks_json" | jq -r '.[].id')
  local task_count=$(echo "$tasks_json" | jq 'length')

  # Check each dependency reference exists
  local invalid_deps=()
  for i in $(seq 0 $((task_count - 1))); do
    local task_id=$(echo "$tasks_json" | jq -r ".[$i].id")
    local deps=$(echo "$tasks_json" | jq -r ".[$i].dependsOn // [] | .[]")

    while IFS= read -r dep; do
      [[ -z "$dep" ]] && continue
      if ! echo "$task_ids" | grep -qx "$dep"; then
        invalid_deps+=("$task_id -> $dep (not found)")
      fi
    done <<< "$deps"
  done

  if [[ ${#invalid_deps[@]} -gt 0 ]]; then
    echo "ERROR: Invalid dependency references:" >&2
    for dep in "${invalid_deps[@]}"; do
      echo "  - $dep" >&2
    done
    return 1
  fi

  # Check for circular dependencies (simple DFS)
  local visited=()
  local rec_stack=()

  has_cycle() {
    local node=$1

    # Add to visited and recursion stack
    visited+=("$node")
    rec_stack+=("$node")

    # Get dependencies of this node
    local node_index=$(echo "$tasks_json" | jq -r "to_entries | map(select(.value.id == \"$node\")) | .[0].key")
    local deps=$(echo "$tasks_json" | jq -r ".[$node_index].dependsOn // [] | .[]")

    while IFS= read -r dep; do
      [[ -z "$dep" ]] && continue

      # If not visited, recurse
      if ! printf '%s\n' "${visited[@]}" | grep -qx "$dep"; then
        if has_cycle "$dep"; then
          return 0
        fi
      # If in recursion stack, cycle found
      elif printf '%s\n' "${rec_stack[@]}" | grep -qx "$dep"; then
        echo "ERROR: Circular dependency detected involving: $dep" >&2
        return 0
      fi
    done <<< "$deps"

    # Remove from recursion stack
    rec_stack=("${rec_stack[@]/$node}")
    return 1
  }

  # Check each node
  while IFS= read -r task_id; do
    [[ -z "$task_id" ]] && continue
    if ! printf '%s\n' "${visited[@]}" | grep -qx "$task_id"; then
      if has_cycle "$task_id"; then
        return 1
      fi
    fi
  done <<< "$task_ids"

  echo "Dependency graph valid" >&2
  return 0
}
```

---

## Phase 4: Code Quality Integration

### 4.1 Built-in Lint Support

**New File:** `scripts/lint-runner.sh`

```bash
#!/bin/bash
# Lint Runner - Auto-detects and runs appropriate linter

detect_and_run_lint() {
  local project_root="${1:-.}"

  cd "$project_root" || return 1

  # Detect project type and run appropriate linter
  if [[ -f "package.json" ]]; then
    # Node.js project
    if jq -e '.scripts.lint' package.json &>/dev/null; then
      echo "Running: npm run lint"
      npm run lint
      return $?
    elif [[ -f ".eslintrc.js" || -f ".eslintrc.json" || -f ".eslintrc" ]]; then
      echo "Running: npx eslint ."
      npx eslint .
      return $?
    fi
  fi

  if [[ -f "pyproject.toml" || -f "setup.py" ]]; then
    # Python project
    if command -v ruff &>/dev/null; then
      echo "Running: ruff check ."
      ruff check .
      return $?
    elif command -v flake8 &>/dev/null; then
      echo "Running: flake8 ."
      flake8 .
      return $?
    elif command -v pylint &>/dev/null; then
      echo "Running: pylint **/*.py"
      pylint **/*.py
      return $?
    fi
  fi

  if [[ -f "Gemfile" ]]; then
    # Ruby project
    if command -v rubocop &>/dev/null; then
      echo "Running: rubocop"
      rubocop
      return $?
    fi
  fi

  if [[ -f "go.mod" ]]; then
    # Go project
    echo "Running: go vet ./..."
    go vet ./...
    return $?
  fi

  echo "No linter detected or configured"
  return 0
}
```

### 4.2 Type Check Support

**New File:** `scripts/typecheck-runner.sh`

```bash
#!/bin/bash
# Type Check Runner - Auto-detects and runs type checker

detect_and_run_typecheck() {
  local project_root="${1:-.}"

  cd "$project_root" || return 1

  # TypeScript
  if [[ -f "tsconfig.json" ]]; then
    if jq -e '.scripts.typecheck' package.json &>/dev/null; then
      echo "Running: npm run typecheck"
      npm run typecheck
      return $?
    elif jq -e '.scripts.tsc' package.json &>/dev/null; then
      echo "Running: npm run tsc"
      npm run tsc
      return $?
    else
      echo "Running: npx tsc --noEmit"
      npx tsc --noEmit
      return $?
    fi
  fi

  # Python with type hints
  if [[ -f "pyproject.toml" || -f "setup.py" ]]; then
    if command -v mypy &>/dev/null; then
      echo "Running: mypy ."
      mypy .
      return $?
    elif command -v pyright &>/dev/null; then
      echo "Running: pyright"
      pyright
      return $?
    fi
  fi

  echo "No type checker detected or configured"
  return 0
}
```

### 4.3 Auto-Detection in Stop Hook

**Add to validation pipeline:**

```bash
validate_lint() {
  local task_index=$1

  # Check if lint is explicitly configured
  local lint_cmd=$(jq -r ".tasks[$task_index].success_criteria.lint.command // \"\"" "$HARNESS_STATE" 2>/dev/null)

  if [[ -n "$lint_cmd" && "$lint_cmd" != "null" ]]; then
    log "INFO" "Running configured lint: $lint_cmd"
    local timeout=$(jq -r ".tasks[$task_index].success_criteria.lint.timeout_seconds // 120" "$HARNESS_STATE")

    cd "$PROJECT_ROOT" 2>/dev/null || true
    local output
    output=$(timeout "$timeout" bash -c "$lint_cmd" 2>&1) || {
      local exit_code=$?
      store_validation_error "$task_index" "lint" "$output"
      return $exit_code
    }
    return 0
  fi

  # Check global auto-lint setting
  local auto_lint=$(jq -r '.globalConfig.quality_gates.auto_lint // false' "$HARNESS_STATE" 2>/dev/null)

  if [[ "$auto_lint" == "true" ]]; then
    log "INFO" "Running auto-detected lint"
    source "${HARNESS_DIR}/../scripts/lint-runner.sh"
    detect_and_run_lint "$PROJECT_ROOT"
    return $?
  fi

  log "DEBUG" "No lint check configured"
  return 0
}

validate_types() {
  local task_index=$1

  # Check if typecheck is explicitly configured
  local typecheck_cmd=$(jq -r ".tasks[$task_index].success_criteria.typecheck.command // \"\"" "$HARNESS_STATE" 2>/dev/null)

  if [[ -n "$typecheck_cmd" && "$typecheck_cmd" != "null" ]]; then
    log "INFO" "Running configured typecheck: $typecheck_cmd"
    local timeout=$(jq -r ".tasks[$task_index].success_criteria.typecheck.timeout_seconds // 180" "$HARNESS_STATE")

    cd "$PROJECT_ROOT" 2>/dev/null || true
    local output
    output=$(timeout "$timeout" bash -c "$typecheck_cmd" 2>&1) || {
      local exit_code=$?
      store_validation_error "$task_index" "typecheck" "$output"
      return $exit_code
    }
    return 0
  fi

  # Check global auto-typecheck setting
  local auto_typecheck=$(jq -r '.globalConfig.quality_gates.auto_typecheck // false' "$HARNESS_STATE" 2>/dev/null)

  if [[ "$auto_typecheck" == "true" ]]; then
    log "INFO" "Running auto-detected typecheck"
    source "${HARNESS_DIR}/../scripts/typecheck-runner.sh"
    detect_and_run_typecheck "$PROJECT_ROOT"
    return $?
  fi

  log "DEBUG" "No typecheck configured"
  return 0
}
```

---

## Phase 5: Observability & Debugging

### 5.1 Structured Logging

**New File:** `scripts/logger.sh`

```bash
#!/bin/bash
# Structured Logger for Task Harness

LOG_LEVEL=${LOG_LEVEL:-INFO}
LOG_FORMAT=${LOG_FORMAT:-json}  # json or text

declare -A LOG_LEVELS=([DEBUG]=0 [INFO]=1 [WARN]=2 [ERROR]=3 [FATAL]=4)

log_structured() {
  local level=$1
  shift
  local message=$*

  # Check log level
  local current_level=${LOG_LEVELS[$LOG_LEVEL]:-1}
  local msg_level=${LOG_LEVELS[$level]:-1}

  if [[ $msg_level -lt $current_level ]]; then
    return 0
  fi

  local timestamp=$(date -u +"%Y-%m-%dT%H:%M:%S.%3NZ")
  local session_id="${SESSION_ID:-unknown}"
  local task_index="${CURRENT_TASK_INDEX:-0}"

  if [[ "$LOG_FORMAT" == "json" ]]; then
    jq -n -c \
      --arg ts "$timestamp" \
      --arg level "$level" \
      --arg msg "$message" \
      --arg session "$session_id" \
      --argjson task "$task_index" \
      '{
        timestamp: $ts,
        level: $level,
        message: $msg,
        session_id: $session,
        task_index: $task
      }'
  else
    echo "[$timestamp] [$level] [session=$session_id task=$task_index] $message"
  fi
}

# Convenience functions
log_debug() { log_structured "DEBUG" "$@"; }
log_info() { log_structured "INFO" "$@"; }
log_warn() { log_structured "WARN" "$@"; }
log_error() { log_structured "ERROR" "$@"; }
log_fatal() { log_structured "FATAL" "$@"; }
```

### 5.2 Metrics Collection

**New File:** `scripts/metrics.sh`

```bash
#!/bin/bash
# Metrics Collector for Task Harness

METRICS_FILE="${HARNESS_DIR}/metrics/${SESSION_ID}.jsonl"

record_metric() {
  local metric_name=$1
  local value=$2
  local tags=${3:-"{}"}

  mkdir -p "$(dirname "$METRICS_FILE")" 2>/dev/null || true

  jq -n -c \
    --arg name "$metric_name" \
    --argjson value "$value" \
    --argjson tags "$tags" \
    '{
      timestamp: (now | todate),
      metric: $name,
      value: $value,
      tags: $tags
    }' >> "$METRICS_FILE"
}

# Pre-defined metrics
metric_task_duration() {
  local task_index=$1
  local duration_seconds=$2
  record_metric "task.duration_seconds" "$duration_seconds" "{\"task_index\": $task_index}"
}

metric_validation_result() {
  local task_index=$1
  local passed=$2  # 1 or 0
  local check_type=$3
  record_metric "validation.result" "$passed" "{\"task_index\": $task_index, \"check_type\": \"$check_type\"}"
}

metric_retry_count() {
  local task_index=$1
  local count=$2
  record_metric "task.retry_count" "$count" "{\"task_index\": $task_index}"
}

metric_gate_duration() {
  local gate_name=$1
  local duration_seconds=$2
  record_metric "gate.duration_seconds" "$duration_seconds" "{\"gate\": \"$gate_name\"}"
}
```

### 5.3 Debug Mode

**Add to stop-hook:**

```bash
# At the top of the script
DEBUG_MODE=${DEBUG_MODE:-false}

debug() {
  if [[ "$DEBUG_MODE" == "true" ]]; then
    echo "[DEBUG] $*" >&2
  fi
}

# Enable verbose output
if [[ "$DEBUG_MODE" == "true" ]]; then
  set -x
fi
```

**New Command:** `commands/debug.md`

```markdown
---
description: Enable debug mode for task harness troubleshooting
argument_hints:
  - session-id
allowed_tools: Bash, Read, Write, Glob, Grep
---

# Debug Task Harness Session

Enable detailed debugging for a task harness session.

## Steps

1. Find the session state file
2. Set DEBUG_MODE environment variable
3. Show recent log entries
4. Display validation history
5. Show current task state

## Debug Commands

```bash
# View recent logs
tail -100 .claude/task-harness/logs/{session-id}.log

# View validation results
ls -la .claude/task-harness/validation/

# View current state
jq '.' .claude/task-harness/sessions/{session-id}.json

# Run validation manually
DEBUG_MODE=true ./scripts/validate-task.sh {session-id} {task-index}
```
```

---

## Phase 6: Safety & Security

### 6.1 Safe Command Execution

**Replace `eval` with safer alternative:**

```bash
# BEFORE (unsafe)
output=$(eval "$VALIDATION_CMD" 2>&1) || exit_code=$?

# AFTER (safer)
run_command_safe() {
  local cmd=$1
  local timeout=${2:-120}
  local workdir=${3:-$PROJECT_ROOT}

  # Validate command doesn't contain dangerous patterns
  if [[ "$cmd" =~ (rm\s+-rf|mkfs|dd\s+if=|>\s*/dev/|chmod\s+777|curl.*\|.*sh) ]]; then
    log "ERROR" "Command contains potentially dangerous pattern: $cmd"
    return 1
  fi

  # Run in subshell with timeout
  (
    cd "$workdir" || exit 1
    timeout "$timeout" bash -c "$cmd"
  )
}

# Usage
output=$(run_command_safe "$VALIDATION_CMD" 120) || exit_code=$?
exit_code=${exit_code:-0}
```

### 6.2 Input Sanitization

**Add to `setup-task-harness.sh`:**

```bash
sanitize_session_id() {
  local input=$1
  # Only allow alphanumeric, dash, underscore
  echo "$input" | tr -cd '[:alnum:]-_'
}

sanitize_task_id() {
  local input=$1
  # Only allow alphanumeric, dash, underscore, dot
  echo "$input" | tr -cd '[:alnum:]-_.'
}

# Usage
SESSION_ID=$(sanitize_session_id "${2:-$(date +%s)-$$}")
```

### 6.3 File Locking for State Updates

**New File:** `scripts/state-lock.sh`

```bash
#!/bin/bash
# State File Locking Utilities

LOCK_TIMEOUT=${LOCK_TIMEOUT:-10}

acquire_lock() {
  local state_file=$1
  local lock_file="${state_file}.lock"

  local start_time=$(date +%s)

  while ! mkdir "$lock_file" 2>/dev/null; do
    local current_time=$(date +%s)
    local elapsed=$((current_time - start_time))

    if [[ $elapsed -ge $LOCK_TIMEOUT ]]; then
      log "ERROR" "Could not acquire lock after ${LOCK_TIMEOUT}s: $lock_file"
      return 1
    fi

    sleep 0.1
  done

  # Store PID in lock directory
  echo $$ > "${lock_file}/pid"
  return 0
}

release_lock() {
  local state_file=$1
  local lock_file="${state_file}.lock"

  rm -rf "$lock_file" 2>/dev/null || true
}

update_state_atomic() {
  local state_file=$1
  local jq_expression=$2

  if ! acquire_lock "$state_file"; then
    return 1
  fi

  trap "release_lock '$state_file'" EXIT

  local tmp_file="${state_file}.tmp.$$"

  if jq "$jq_expression" "$state_file" > "$tmp_file" 2>/dev/null; then
    mv "$tmp_file" "$state_file"
    release_lock "$state_file"
    trap - EXIT
    return 0
  else
    rm -f "$tmp_file"
    release_lock "$state_file"
    trap - EXIT
    return 1
  fi
}
```

---

## Phase 7: Documentation & Testing

### 7.1 Updated YAML Schema Documentation

**Add to `docs/yaml-schema.md`:**

```markdown
## Quality Gates (v3.0)

Task Harness v3.0 introduces comprehensive quality gates that must pass before a task is marked complete.

### Gate Types

| Gate | Description | Default |
|------|-------------|---------|
| `required_files` | Verify files exist | Enabled if specified |
| `required_changes` | Verify code patterns present | Enabled if specified |
| `lint` | Run linter | Disabled |
| `typecheck` | Run type checker | Disabled |
| `tests_must_pass` | Run test suite | Disabled |
| `validation_command` | Custom command | Disabled |

### Configuration Example

```yaml
success_criteria:
  required_files:
    - src/services/auth.js
    - src/models/user.js
  required_changes:
    - "class AuthService"
    - "async function login"
  lint:
    command: "npm run lint"
    timeout_seconds: 120
    fail_on_warning: false
  typecheck:
    command: "npm run tsc --noEmit"
    timeout_seconds: 180
  tests_must_pass:
    command: "npm test -- --coverage"
    timeout_seconds: 300
  validation_command: "curl -s http://localhost:3000/health | grep -q 'ok'"
```

### Validation Order

1. Required files check
2. Required changes check
3. Lint check
4. Type check
5. Test execution
6. Custom validation command

All gates must pass for task completion. Failures trigger retry logic.
```

### 7.2 Test Suite

**New Directory:** `tests/`

```bash
tests/
├── unit/
│   ├── test_validate_required_files.sh
│   ├── test_validate_required_changes.sh
│   ├── test_dependency_graph.sh
│   └── test_sanitization.sh
├── integration/
│   ├── test_full_session.sh
│   ├── test_retry_logic.sh
│   └── test_parallel_groups.sh
├── fixtures/
│   ├── valid-harness.yaml
│   ├── invalid-deps.yaml
│   └── circular-deps.yaml
└── run_tests.sh
```

**Sample Test:** `tests/unit/test_validate_required_files.sh`

```bash
#!/bin/bash
# Test: validate_required_files function

source "$(dirname "$0")/../../hooks/task-harness-stop-hook.sh"

setup() {
  TEST_DIR=$(mktemp -d)
  PROJECT_ROOT="$TEST_DIR"
  HARNESS_STATE="$TEST_DIR/state.json"
  HARNESS_DIR="$TEST_DIR/.claude/task-harness"
  mkdir -p "$HARNESS_DIR/logs"
}

teardown() {
  rm -rf "$TEST_DIR"
}

test_missing_files_should_fail() {
  setup

  # Create state with required files
  cat > "$HARNESS_STATE" << 'EOF'
{
  "tasks": [{
    "success_criteria": {
      "required_files": ["src/missing.js", "src/also-missing.js"]
    }
  }]
}
EOF

  # Should fail because files don't exist
  if validate_required_files 0; then
    echo "FAIL: Expected validation to fail for missing files"
    teardown
    return 1
  fi

  echo "PASS: Missing files correctly detected"
  teardown
  return 0
}

test_existing_files_should_pass() {
  setup

  # Create required files
  mkdir -p "$TEST_DIR/src"
  touch "$TEST_DIR/src/exists.js"

  cat > "$HARNESS_STATE" << 'EOF'
{
  "tasks": [{
    "success_criteria": {
      "required_files": ["src/exists.js"]
    }
  }]
}
EOF

  if ! validate_required_files 0; then
    echo "FAIL: Expected validation to pass for existing files"
    teardown
    return 1
  fi

  echo "PASS: Existing files correctly validated"
  teardown
  return 0
}

# Run tests
test_missing_files_should_fail
test_existing_files_should_pass
```

### 7.3 Migration Guide

**New File:** `docs/migration-v2-to-v3.md`

```markdown
# Migration Guide: v2.1 to v3.0

## Breaking Changes

### 1. Validation Now Required
In v3.0, `success_criteria` fields are actually validated. Previously they were stored but not checked.

**Action Required:** Review your YAML files and ensure `required_files` and `required_changes` are accurate.

### 2. New State Schema
The state file now includes:
- `validationErrors` array per task
- `lastValidationSummary` object per task
- `validationHistory` array per task

**Action Required:** Existing sessions should be completed or archived before upgrading.

### 3. Quality Gates
New `quality_gates` configuration in `global_config`.

**Action Required:** Review default gate settings and customize as needed.

## New Features

### Lint and Type Check Support
```yaml
success_criteria:
  lint:
    command: "npm run lint"
  typecheck:
    command: "npm run tsc --noEmit"
```

### Structured Error Reporting
Validation errors now include detailed context and suggested fixes.

### File Locking
State updates are now atomic with file locking to prevent corruption.

## Upgrade Steps

1. Archive existing sessions: `./scripts/cleanup-harness.sh <session-id> --archive`
2. Update plugin files
3. Review YAML files for accurate `success_criteria`
4. Test with a simple harness before production use
```

---

## Implementation Schedule

### Week 1: Critical Validation Fixes (Phase 1)
- [ ] Implement `validate_required_files()`
- [ ] Implement `validate_required_changes()`
- [ ] Implement `validate_tests_must_pass()`
- [ ] Update `run_validation()` to call all checks
- [ ] Add validation error storage
- [ ] Update YAML schema documentation

### Week 2: Quality Gate Framework (Phase 2)
- [ ] Create `quality-gate.sh` script
- [ ] Add gate configuration to schema
- [ ] Implement gate timeout handling
- [ ] Create gate profiles documentation
- [ ] Test gate pipeline

### Week 3: Error Detection (Phase 3)
- [ ] Implement structured error reporter
- [ ] Enhance retry prompts with error context
- [ ] Add dependency graph validation
- [ ] Test circular dependency detection

### Week 4: Code Quality Integration (Phase 4)
- [ ] Create `lint-runner.sh`
- [ ] Create `typecheck-runner.sh`
- [ ] Add `validate_lint()` function
- [ ] Add `validate_types()` function
- [ ] Test auto-detection

### Week 5: Observability (Phase 5)
- [ ] Implement structured logging
- [ ] Add metrics collection
- [ ] Create debug command
- [ ] Test debug mode

### Week 6: Safety & Security (Phase 6)
- [ ] Replace eval with safe execution
- [ ] Add input sanitization
- [ ] Implement file locking
- [ ] Security review

### Week 7: Documentation & Testing (Phase 7)
- [ ] Update all documentation
- [ ] Create test suite
- [ ] Write migration guide
- [ ] Final testing

### Week 8: Release
- [ ] Version bump to 3.0.0
- [ ] Release notes
- [ ] Announce upgrade

---

## Risk Assessment

### High Risk
| Risk | Mitigation |
|------|------------|
| Breaking existing sessions | Provide migration guide, archive command |
| Validation too strict | Allow bypass flags, gradual rollout |
| Performance impact | Add timeouts, parallel validation |

### Medium Risk
| Risk | Mitigation |
|------|------------|
| File locking deadlocks | Implement timeout, stale lock detection |
| False positive validations | Improve pattern matching, user feedback |
| Increased complexity | Clear documentation, sensible defaults |

### Low Risk
| Risk | Mitigation |
|------|------------|
| Schema changes | Backward compatible where possible |
| New dependencies | Use built-in tools where possible |

---

## Success Criteria for v3.0

1. **100% Validation Coverage** - All `success_criteria` fields are validated
2. **Zero Command Injection** - All user commands executed safely
3. **Atomic State Updates** - No state corruption under parallel execution
4. **Actionable Errors** - All validation failures include fix suggestions
5. **Full Test Coverage** - Unit and integration tests for all validation logic
6. **Documentation Complete** - Schema, migration guide, and examples updated

---

## Appendix: File Change Summary

### New Files
- `scripts/quality-gate.sh`
- `scripts/lint-runner.sh`
- `scripts/typecheck-runner.sh`
- `scripts/error-reporter.sh`
- `scripts/logger.sh`
- `scripts/metrics.sh`
- `scripts/state-lock.sh`
- `commands/debug.md`
- `docs/gate-profiles.md`
- `docs/migration-v2-to-v3.md`
- `tests/` directory

### Modified Files
- `hooks/task-harness-stop-hook.sh` (major changes)
- `scripts/setup-task-harness.sh` (dependency validation, new fields)
- `scripts/validate-task.sh` (comprehensive validation)
- `docs/yaml-schema.md` (quality gates, lint, typecheck)
- `.claude-plugin/plugin.json` (version bump)
- `README.md` (v3.0 features)

### Unchanged Files
- `commands/start.md`
- `commands/status.md`
- `commands/resume.md`
- `commands/cancel.md`
- `scripts/cleanup-harness.sh`
- `scripts/curate-context.sh`
- `agents/context-curator.md`
