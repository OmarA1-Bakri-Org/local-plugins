#!/bin/bash
# Setup Task Harness Session (v3.0)
# Initializes state from a YAML task list with validation

set -euo pipefail

#######################################
# Input Sanitization (v3.0)
#######################################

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

#######################################
# Dependency Graph Validation (v3.0)
#######################################

validate_dependency_graph() {
  local tasks_json="$1"

  echo "INFO: Validating dependency graph..." >&2

  local task_count=$(echo "$tasks_json" | jq 'length')

  if [[ "$task_count" -eq 0 ]]; then
    echo "INFO: No tasks to validate" >&2
    return 0
  fi

  # Extract all task IDs
  local task_ids=$(echo "$tasks_json" | jq -r '.[].id')

  # Check each dependency reference exists
  local has_error=false
  for i in $(seq 0 $((task_count - 1))); do
    local task_id=$(echo "$tasks_json" | jq -r ".[$i].id")
    local deps=$(echo "$tasks_json" | jq -r ".[$i].dependsOn // [] | .[]" 2>/dev/null)

    while IFS= read -r dep; do
      dep="${dep%$'\r'}"  # Strip Windows carriage return
      [[ -z "$dep" ]] && continue
      if ! echo "$task_ids" | grep -qx "$dep"; then
        echo "ERROR: Task '$task_id' references non-existent dependency: '$dep'" >&2
        has_error=true
      fi
    done <<< "$deps"
  done

  if [[ "$has_error" == "true" ]]; then
    echo "ERROR: Dependency validation failed - invalid references found" >&2
    return 1
  fi

  # Check for circular dependencies using simple path tracking
  local -A visited
  local -A in_stack

  check_cycle() {
    local node=$1
    local path=$2

    # Mark as visited and in current recursion stack
    visited[$node]=1
    in_stack[$node]=1

    # Get dependencies of this node
    local node_deps=$(echo "$tasks_json" | jq -r "map(select(.id == \"$node\")) | .[0].dependsOn // [] | .[]" 2>/dev/null)

    while IFS= read -r dep; do
      dep="${dep%$'\r'}"  # Strip Windows carriage return
      [[ -z "$dep" ]] && continue

      # If not visited, recurse
      if [[ -z "${visited[$dep]:-}" ]]; then
        if ! check_cycle "$dep" "$path -> $dep"; then
          return 1
        fi
      # If in current stack, we have a cycle
      elif [[ -n "${in_stack[$dep]:-}" ]]; then
        echo "ERROR: Circular dependency detected: $path -> $dep" >&2
        return 1
      fi
    done <<< "$node_deps"

    # Remove from recursion stack
    unset "in_stack[$node]"
    return 0
  }

  # Check each node for cycles
  while IFS= read -r task_id; do
    task_id="${task_id%$'\r'}"  # Strip Windows carriage return
    [[ -z "$task_id" ]] && continue
    if [[ -z "${visited[$task_id]:-}" ]]; then
      if ! check_cycle "$task_id" "$task_id"; then
        return 1
      fi
    fi
  done <<< "$task_ids"

  echo "INFO: Dependency graph valid - no cycles or invalid references" >&2
  return 0
}

#######################################
# Usage
#######################################

usage() {
  echo "Usage: $0 <yaml-file> [session-id] [--dry-run]"
  echo ""
  echo "Arguments:"
  echo "  yaml-file   Path to task list YAML file"
  echo "  session-id  Optional session ID (auto-generated if not provided)"
  echo ""
  echo "Options:"
  echo "  --dry-run   Preview tasks without creating a session"
  echo ""
  echo "Version: 3.1.0"
  exit 1
}

#######################################
# Dry Run Display
#######################################

print_dry_run_report() {
  local yaml_file="$1"
  local harness_name="$2"
  local tasks_json="$3"
  local global_workflow="$4"
  local auto_commit="$5"
  local commit_template="$6"
  local max_retries="$7"
  local max_iterations="$8"

  local task_count=$(echo "$tasks_json" | jq 'length')

  echo ""
  echo "========================================"
  echo "DRY RUN - Task Harness Preview"
  echo "========================================"
  echo "File: $yaml_file"
  echo "Harness Name: $harness_name"
  echo "Total Tasks: $task_count"
  echo "Default Workflow: $global_workflow"
  echo ""

  # Configuration summary
  echo "Configuration:"
  echo "  Max Retries: $max_retries"
  echo "  Max Iterations: $max_iterations"
  echo "  Auto Commit: $auto_commit"
  if [[ "$auto_commit" == "true" ]]; then
    echo "  Commit Template: $commit_template"
  fi
  echo ""

  # Task listing
  echo "Tasks to Execute:"
  echo "----------------------------------------"
  for i in $(seq 0 $((task_count - 1))); do
    local task_id=$(echo "$tasks_json" | jq -r ".[$i].id")
    local task_name=$(echo "$tasks_json" | jq -r ".[$i].name")
    local task_workflow=$(echo "$tasks_json" | jq -r ".[$i].workflow")
    local task_phase=$(echo "$tasks_json" | jq -r ".[$i].phase // \"default\"")
    local deps=$(echo "$tasks_json" | jq -r ".[$i].dependsOn | if length > 0 then join(\", \") else \"none\" end")

    printf "%2d. [%s] %s\n" $((i + 1)) "$task_id" "$task_name"
    echo "    Workflow: $task_workflow | Phase: $task_phase"
    echo "    Depends on: $deps"
  done
  echo ""

  # Quality gates summary
  echo "Quality Gates Summary:"
  echo "----------------------------------------"
  local with_tests=0
  local with_lint=0
  local with_typecheck=0
  local with_validation=0
  local with_required_files=0

  for i in $(seq 0 $((task_count - 1))); do
    local tests=$(echo "$tasks_json" | jq -r ".[$i].success_criteria.tests_must_pass // \"\"")
    local lint=$(echo "$tasks_json" | jq -r ".[$i].success_criteria.lint // \"\"")
    local typecheck=$(echo "$tasks_json" | jq -r ".[$i].success_criteria.typecheck // \"\"")
    local validation=$(echo "$tasks_json" | jq -r ".[$i].success_criteria.validation_command // \"\"")
    local req_files=$(echo "$tasks_json" | jq -r ".[$i].success_criteria.required_files | length")

    [[ -n "$tests" && "$tests" != "null" ]] && ((with_tests++))
    [[ -n "$lint" && "$lint" != "null" ]] && ((with_lint++))
    [[ -n "$typecheck" && "$typecheck" != "null" ]] && ((with_typecheck++))
    [[ -n "$validation" && "$validation" != "null" ]] && ((with_validation++))
    [[ "$req_files" -gt 0 ]] && ((with_required_files++))
  done

  echo "  Tasks with tests: $with_tests"
  echo "  Tasks with lint: $with_lint"
  echo "  Tasks with typecheck: $with_typecheck"
  echo "  Tasks with validation_command: $with_validation"
  echo "  Tasks with required_files: $with_required_files"
  echo ""

  # Dependency graph visualization
  echo "Dependency Graph:"
  echo "----------------------------------------"
  local has_deps=false
  for i in $(seq 0 $((task_count - 1))); do
    local task_id=$(echo "$tasks_json" | jq -r ".[$i].id")
    local deps=$(echo "$tasks_json" | jq -r ".[$i].dependsOn // [] | .[]" 2>/dev/null)

    if [[ -n "$deps" ]]; then
      has_deps=true
      while IFS= read -r dep; do
        dep="${dep%$'\r'}"  # Strip Windows carriage return
        [[ -z "$dep" ]] && continue
        echo "  $dep --> $task_id"
      done <<< "$deps"
    fi
  done

  if [[ "$has_deps" == "false" ]]; then
    echo "  (No dependencies - tasks run sequentially)"
  fi
  echo ""

  # Final status
  echo "========================================"
  echo "Validation: PASSED"
  echo "Ready to execute: /task-harness:start $yaml_file"
  echo "========================================"
  echo ""
}

#######################################
# Main
#######################################

# Parse arguments
DRY_RUN=false
YAML_FILE=""
RAW_SESSION_ID=""

for arg in "$@"; do
  case $arg in
    --dry-run)
      DRY_RUN=true
      ;;
    -*)
      echo "Unknown option: $arg"
      usage
      ;;
    *)
      if [[ -z "$YAML_FILE" ]]; then
        YAML_FILE="$arg"
      elif [[ -z "$RAW_SESSION_ID" ]]; then
        RAW_SESSION_ID="$arg"
      fi
      ;;
  esac
done

RAW_SESSION_ID="${RAW_SESSION_ID:-$(date +%s)-$$}"
SESSION_ID=$(sanitize_session_id "$RAW_SESSION_ID")

if [[ -z "$YAML_FILE" ]]; then
  usage
fi

if [[ ! -f "$YAML_FILE" ]]; then
  echo "ERROR: YAML file not found: $YAML_FILE"
  exit 1
fi

# Check for required tools
if ! command -v yq &> /dev/null; then
  echo "WARNING: yq not found, falling back to basic parsing"
  USE_YQ=false
else
  USE_YQ=true
fi

# Create directories
HARNESS_DIR=".claude/task-harness"
mkdir -p "${HARNESS_DIR}/sessions"
mkdir -p "${HARNESS_DIR}/logs"
mkdir -p "${HARNESS_DIR}/validation"
mkdir -p "${HARNESS_DIR}/checkpoints"

# Parse YAML and create JSON state
STATE_FILE="${HARNESS_DIR}/sessions/${SESSION_ID}.json"

if [[ "$USE_YQ" == "true" ]]; then
  # Use yq for proper YAML parsing
  HARNESS_NAME=$(yq -r '.harness.metadata.name // "unnamed"' "$YAML_FILE")
  MAX_RETRIES=$(yq -r '.harness.global_config.retry_policy.max_retries // 2' "$YAML_FILE")
  MAX_ITERATIONS=$(yq -r '.harness.global_config.max_iterations_per_task // 20' "$YAML_FILE")

  # Parse on_task_complete configuration (v2.1)
  AUTO_COMMIT=$(yq -r '.harness.global_config.on_task_complete.auto_commit // false' "$YAML_FILE")
  COMMIT_TEMPLATE=$(yq -r '.harness.global_config.on_task_complete.commit_message_template // "feat({task_id}): {task_name}"' "$YAML_FILE")

  # Parse global workflow default (v2.1)
  GLOBAL_WORKFLOW=$(yq -r '.harness.global_config.workflow // "ralph-loop"' "$YAML_FILE")

  # Extract tasks (with workflow field)
  TASKS_JSON=$(yq -o=json '.harness.tasks' "$YAML_FILE" | jq --arg globalWorkflow "$GLOBAL_WORKFLOW" 'map({
    id: .id,
    name: .name,
    phase: (.phase // "default"),
    workflow: (.workflow // $globalWorkflow),
    objective: (.objective // .prompt // "Complete this task"),
    constraints: {
      must_use: (.constraints.must_use // []),
      must_not_use: (.constraints.must_not_use // []),
      scope: (.constraints.scope // null)
    },
    hints: {
      suggested_approach: (.hints.suggested_approach // null),
      relevant_files: (.hints.relevant_files // []),
      similar_examples: (.hints.similar_examples // [])
    },
    success_criteria: {
      required_files: (.success_criteria.required_files // []),
      required_changes: (.success_criteria.required_changes // []),
      validation_command: (.success_criteria.validation_command // null),
      tests_must_pass: (.success_criteria.tests_must_pass // null),
      lint: (.success_criteria.lint // null),
      typecheck: (.success_criteria.typecheck // null)
    },
    completionPromise: (.completion_detection.promise_text // "TASK_COMPLETE"),
    validation: {
      type: (.completion_detection.method // "promise"),
      command: (.completion_detection.validation_command // (.success_criteria.validation_command // null))
    },
    dependsOn: (.depends_on // []),
    maxIterations: (.max_iterations // '"$MAX_ITERATIONS"'),
    status: "pending",
    retryCount: 0,
    iteration: 0,
    context: null
  })')
else
  # Fallback: basic parsing for simple YAML
  HARNESS_NAME=$(grep -E '^\s+name:' "$YAML_FILE" | head -1 | sed 's/.*name:\s*"\?\([^"]*\)"\?/\1/' | tr -d '"')
  HARNESS_NAME="${HARNESS_NAME:-unnamed}"
  MAX_RETRIES=2
  MAX_ITERATIONS=20
  AUTO_COMMIT="false"
  COMMIT_TEMPLATE="feat({task_id}): {task_name}"
  GLOBAL_WORKFLOW="ralph-loop"

  # Count tasks by looking for "- id:" patterns
  TASK_COUNT=$(grep -c '^\s*-\s*id:' "$YAML_FILE" || echo "0")

  if [[ "$TASK_COUNT" -gt 0 ]]; then
    echo "INFO: Found $TASK_COUNT tasks (basic parsing mode)"
    echo "WARNING: Basic parsing mode has limited support. Install yq for full features."

    # Create placeholder tasks
    TASKS_JSON=$(jq -n --argjson count "$TASK_COUNT" '[range($count) | {
      id: ("task-" + (. | tostring)),
      name: ("Task " + ((. + 1) | tostring)),
      phase: "default",
      objective: "Complete this task. Review YAML file for full objective.",
      constraints: {
        must_use: [],
        must_not_use: [],
        scope: null
      },
      hints: {
        suggested_approach: null,
        relevant_files: [],
        similar_examples: []
      },
      success_criteria: {
        required_files: [],
        required_changes: [],
        validation_command: null,
        tests_must_pass: null
      },
      completionPromise: "TASK_COMPLETE",
      validation: {type: "promise", command: null},
      dependsOn: [],
      maxIterations: 20,
      status: "pending",
      retryCount: 0,
      iteration: 0,
      context: null
    }]')
  else
    TASKS_JSON='[]'
  fi
fi

# Validate dependency graph (v3.0)
if ! validate_dependency_graph "$TASKS_JSON"; then
  echo "ERROR: Dependency validation failed. Please fix the YAML file."
  exit 1
fi

# Handle dry-run mode
if [[ "$DRY_RUN" == "true" ]]; then
  print_dry_run_report "$YAML_FILE" "$HARNESS_NAME" "$TASKS_JSON" "$GLOBAL_WORKFLOW" "$AUTO_COMMIT" "$COMMIT_TEMPLATE" "$MAX_RETRIES" "$MAX_ITERATIONS"
  exit 0
fi

# Create initial state
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
TOTAL_TASKS=$(echo "$TASKS_JSON" | jq 'length')

# Convert AUTO_COMMIT to JSON boolean
if [[ "$AUTO_COMMIT" == "true" ]]; then
  AUTO_COMMIT_JSON="true"
else
  AUTO_COMMIT_JSON="false"
fi

jq -n \
  --arg sessionId "$SESSION_ID" \
  --arg harnessName "$HARNESS_NAME" \
  --arg yamlFile "$YAML_FILE" \
  --arg timestamp "$TIMESTAMP" \
  --argjson maxRetries "$MAX_RETRIES" \
  --argjson maxIterations "$MAX_ITERATIONS" \
  --argjson totalTasks "$TOTAL_TASKS" \
  --argjson autoCommit "$AUTO_COMMIT_JSON" \
  --arg commitTemplate "$COMMIT_TEMPLATE" \
  --arg globalWorkflow "$GLOBAL_WORKFLOW" \
  --argjson tasks "$TASKS_JSON" \
  '{
    version: "3.0",
    schema: "sequential-v3",
    sessionId: $sessionId,
    harnessName: $harnessName,
    yamlFile: $yamlFile,
    status: "pending",
    currentTaskIndex: 0,
    totalTasks: $totalTasks,
    maxRetries: $maxRetries,
    maxIterations: $maxIterations,
    globalWorkflow: $globalWorkflow,
    onTaskComplete: {
      autoCommit: $autoCommit,
      commitMessageTemplate: $commitTemplate
    },
    createdAt: $timestamp,
    startedAt: null,
    completedAt: null,
    finalMessage: null,
    tasks: $tasks
  }' > "$STATE_FILE"

echo "SUCCESS"
echo "SESSION_ID=$SESSION_ID"
echo "STATE_FILE=$STATE_FILE"
echo "HARNESS_NAME=$HARNESS_NAME"
echo "TOTAL_TASKS=$TOTAL_TASKS"
echo "SCHEMA=sequential-v3.0"

# Generate emphatic agent prompt template
TASK_LIST=$(echo "$TASKS_JSON" | jq -r 'to_entries | map("  \(.key + 1). \(.value.name) [\(.value.workflow)]") | join("\n")')
PROMISE_LIST=$(echo "$TASKS_JSON" | jq -r 'to_entries | map("  - Task \(.key + 1): <promise>\(.value.completionPromise)</promise>") | join("\n")')

cat << PROMPT_EOF

=== AGENT PROMPT TEMPLATE (use this EXACTLY) ===

You are executing Task Harness session $SESSION_ID.

**YOUR MISSION: Complete ALL $TOTAL_TASKS tasks sequentially. Do NOT stop early.**

Tasks to complete:
$TASK_LIST

**EXECUTION RULES:**
1. Execute tasks IN ORDER from task 1 to task $TOTAL_TASKS
2. For EACH task: Read objective from state file → Implement solution → Output completion promise
3. After outputting a completion promise, IMMEDIATELY proceed to the next task
4. Do NOT stop until ALL $TOTAL_TASKS tasks are complete
5. The session is ONLY complete when task $TOTAL_TASKS outputs its completion promise

**COMPLETION PROMISES (output these EXACTLY when each task is done):**
$PROMISE_LIST

**STATE FILE:** $STATE_FILE (read this for full task objectives and constraints)

**START NOW with Task 1**

=== END PROMPT TEMPLATE ===
PROMPT_EOF
