#!/bin/bash
# Task Harness YAML Validator
# Pre-validates YAML files before execution

set -uo pipefail

#######################################
# Configuration
#######################################

YAML_FILE="${1:-}"
VERBOSE="${VERBOSE:-false}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

#######################################
# Validation Results
#######################################

declare -a ERRORS=()
declare -a WARNINGS=()
VALID=true

add_error() {
  ERRORS+=("$1")
  VALID=false
}

add_warning() {
  WARNINGS+=("$1")
}

#######################################
# Usage
#######################################

usage() {
  cat <<EOF
Usage: $0 <yaml-file>

Task Harness YAML Validator v3.0

Arguments:
  yaml-file    Path to task harness YAML file

Environment:
  VERBOSE=true    Show detailed output

Example:
  $0 tasks/my-feature.yaml
EOF
  exit 1
}

#######################################
# Validators
#######################################

validate_file_exists() {
  if [[ -z "$YAML_FILE" ]]; then
    add_error "No YAML file specified"
    return 1
  fi

  if [[ ! -f "$YAML_FILE" ]]; then
    add_error "File not found: $YAML_FILE"
    return 1
  fi

  return 0
}

validate_yaml_syntax() {
  if ! command -v yq &> /dev/null; then
    add_warning "yq not installed - skipping full YAML validation"
    return 0
  fi

  if ! yq eval '.' "$YAML_FILE" > /dev/null 2>&1; then
    add_error "Invalid YAML syntax"
    return 1
  fi

  return 0
}

validate_schema() {
  if ! command -v yq &> /dev/null; then
    return 0
  fi

  # Check harness.metadata.name
  local name=$(yq -r '.harness.metadata.name // ""' "$YAML_FILE" 2>/dev/null)
  if [[ -z "$name" || "$name" == "null" ]]; then
    add_warning "Missing harness.metadata.name"
  fi

  # Check tasks array exists
  local task_count=$(yq -r '.harness.tasks | length' "$YAML_FILE" 2>/dev/null)
  if [[ "$task_count" -eq 0 || "$task_count" == "null" ]]; then
    add_error "No tasks defined in harness.tasks"
    return 1
  fi

  return 0
}

validate_tasks() {
  if ! command -v yq &> /dev/null; then
    return 0
  fi

  local task_count=$(yq -r '.harness.tasks | length' "$YAML_FILE" 2>/dev/null)

  # Check for duplicate IDs
  local ids=$(yq -r '.harness.tasks[].id' "$YAML_FILE" 2>/dev/null)
  local duplicates=$(echo "$ids" | sort | uniq -d)
  if [[ -n "$duplicates" ]]; then
    add_error "Duplicate task IDs: $duplicates"
  fi

  # Validate each task
  for ((i=0; i<task_count; i++)); do
    local task_id=$(yq -r ".harness.tasks[$i].id // \"\"" "$YAML_FILE")
    local task_name=$(yq -r ".harness.tasks[$i].name // \"\"" "$YAML_FILE")
    local task_obj=$(yq -r ".harness.tasks[$i].objective // .harness.tasks[$i].prompt // \"\"" "$YAML_FILE")

    if [[ -z "$task_id" ]]; then
      add_error "Task $i missing required 'id' field"
    fi

    if [[ -z "$task_name" ]]; then
      add_warning "Task '$task_id' missing 'name' field"
    fi

    if [[ -z "$task_obj" ]]; then
      add_warning "Task '$task_id' missing 'objective' or 'prompt' field"
    fi
  done

  return 0
}

validate_dependencies() {
  if ! command -v yq &> /dev/null; then
    return 0
  fi

  local task_count=$(yq -r '.harness.tasks | length' "$YAML_FILE" 2>/dev/null)
  local all_ids=$(yq -r '.harness.tasks[].id' "$YAML_FILE" 2>/dev/null)

  # Check each dependency reference exists
  for ((i=0; i<task_count; i++)); do
    local task_id=$(yq -r ".harness.tasks[$i].id" "$YAML_FILE")
    local deps=$(yq -r ".harness.tasks[$i].depends_on // [] | .[]" "$YAML_FILE" 2>/dev/null)

    while IFS= read -r dep; do
      [[ -z "$dep" ]] && continue
      if ! echo "$all_ids" | grep -qx "$dep"; then
        add_error "Task '$task_id' references non-existent dependency: '$dep'"
      fi
    done <<< "$deps"
  done

  # Check for circular dependencies using simple path tracking
  declare -A visited
  declare -A in_stack

  check_cycle() {
    local node=$1
    local path=$2

    visited[$node]=1
    in_stack[$node]=1

    local node_deps=$(yq -r "(.harness.tasks[] | select(.id == \"$node\")).depends_on // [] | .[]" "$YAML_FILE" 2>/dev/null)

    while IFS= read -r dep; do
      [[ -z "$dep" ]] && continue

      if [[ -z "${visited[$dep]:-}" ]]; then
        if ! check_cycle "$dep" "$path -> $dep"; then
          return 1
        fi
      elif [[ -n "${in_stack[$dep]:-}" ]]; then
        add_error "Circular dependency detected: $path -> $dep"
        return 1
      fi
    done <<< "$node_deps"

    unset "in_stack[$node]"
    return 0
  }

  local task_ids=$(yq -r '.harness.tasks[].id' "$YAML_FILE" 2>/dev/null)
  while IFS= read -r task_id; do
    [[ -z "$task_id" ]] && continue
    if [[ -z "${visited[$task_id]:-}" ]]; then
      check_cycle "$task_id" "$task_id" || true
    fi
  done <<< "$task_ids"

  return 0
}

count_quality_gates() {
  if ! command -v yq &> /dev/null; then
    echo "0 0 0 0"
    return
  fi

  local task_count=$(yq -r '.harness.tasks | length' "$YAML_FILE" 2>/dev/null)
  local with_tests=0
  local with_lint=0
  local with_typecheck=0
  local with_validation=0

  for ((i=0; i<task_count; i++)); do
    local tests=$(yq -r ".harness.tasks[$i].success_criteria.tests_must_pass // \"\"" "$YAML_FILE")
    local lint=$(yq -r ".harness.tasks[$i].success_criteria.lint // \"\"" "$YAML_FILE")
    local typecheck=$(yq -r ".harness.tasks[$i].success_criteria.typecheck // \"\"" "$YAML_FILE")
    local validation=$(yq -r ".harness.tasks[$i].success_criteria.validation_command // \"\"" "$YAML_FILE")

    [[ -n "$tests" && "$tests" != "null" ]] && ((with_tests++))
    [[ -n "$lint" && "$lint" != "null" ]] && ((with_lint++))
    [[ -n "$typecheck" && "$typecheck" != "null" ]] && ((with_typecheck++))
    [[ -n "$validation" && "$validation" != "null" ]] && ((with_validation++))
  done

  echo "$with_tests $with_lint $with_typecheck $with_validation"
}

#######################################
# Report Generation
#######################################

print_report() {
  local task_count=$(yq -r '.harness.tasks | length' "$YAML_FILE" 2>/dev/null || echo "?")
  local harness_name=$(yq -r '.harness.metadata.name // "unnamed"' "$YAML_FILE" 2>/dev/null || echo "unknown")

  echo ""
  echo "========================================"
  echo "YAML Validation Report"
  echo "========================================"
  echo "File: $YAML_FILE"

  if [[ "$VALID" == "true" ]]; then
    echo -e "Status: ${GREEN}VALID ✓${NC}"
  else
    echo -e "Status: ${RED}INVALID ✗${NC}"
  fi

  echo ""
  echo "Metadata:"
  echo "  Name: $harness_name"
  echo "  Tasks: $task_count"

  # Task summary
  if command -v yq &> /dev/null && [[ "$task_count" != "?" ]]; then
    echo ""
    echo "Task Summary:"
    for ((i=0; i<task_count; i++)); do
      local tid=$(yq -r ".harness.tasks[$i].id" "$YAML_FILE")
      local tname=$(yq -r ".harness.tasks[$i].name // \"(unnamed)\"" "$YAML_FILE")
      echo "  • $tid - $tname"
    done
  fi

  # Quality gates
  read -r with_tests with_lint with_typecheck with_validation <<< "$(count_quality_gates)"
  echo ""
  echo "Quality Gates:"
  echo "  Tasks with tests: $with_tests"
  echo "  Tasks with lint: $with_lint"
  echo "  Tasks with typecheck: $with_typecheck"
  echo "  Tasks with validation_command: $with_validation"

  # Warnings
  if [[ ${#WARNINGS[@]} -gt 0 ]]; then
    echo ""
    echo -e "${YELLOW}Warnings:${NC}"
    for warn in "${WARNINGS[@]}"; do
      echo "  ⚠ $warn"
    done
  fi

  # Errors
  if [[ ${#ERRORS[@]} -gt 0 ]]; then
    echo ""
    echo -e "${RED}Errors:${NC}"
    for err in "${ERRORS[@]}"; do
      echo "  ✗ $err"
    done
  fi

  echo ""
  echo "========================================"

  if [[ "$VALID" == "true" ]]; then
    echo -e "${GREEN}Ready to start:${NC} /task-harness:start $YAML_FILE"
  else
    echo -e "${RED}Fix errors before starting.${NC}"
  fi

  echo ""
}

#######################################
# Main
#######################################

main() {
  if [[ -z "$YAML_FILE" ]]; then
    usage
  fi

  # Run all validators
  validate_file_exists || true
  [[ "$VALID" == "true" ]] && validate_yaml_syntax || true
  [[ "$VALID" == "true" ]] && validate_schema || true
  [[ "$VALID" == "true" ]] && validate_tasks || true
  [[ "$VALID" == "true" ]] && validate_dependencies || true

  # Print report
  print_report

  # Exit with appropriate code
  if [[ "$VALID" == "true" ]]; then
    exit 0
  else
    exit 1
  fi
}

main "$@"
