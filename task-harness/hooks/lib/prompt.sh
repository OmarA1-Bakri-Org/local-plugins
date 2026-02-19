#!/bin/bash
# Task Harness - Prompt Building Module
# Provides functions for building dynamic task prompts

# Source logging if not already loaded
[[ -z "${LOG_LEVELS[INFO]+x}" ]] && source "${BASH_SOURCE%/*}/logging.sh"

#######################################
# Context Building
#######################################

# Build context from previous completed tasks
# Usage: build_previous_work_context <task_index>
# Outputs: Markdown-formatted context string
build_previous_work_context() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local context=""

  [[ -z "$state_file" || ! -f "$state_file" ]] && return

  for ((i=0; i<task_index; i++)); do
    local prev_name=$(jq -r ".tasks[$i].name // \"Task $i\"" "$state_file")
    local prev_status=$(jq -r ".tasks[$i].status // \"unknown\"" "$state_file")
    local prev_objective=$(jq -r ".tasks[$i].objective // \"\"" "$state_file")
    local prev_files=$(jq -r ".tasks[$i].context.filesChanged // \"\"" "$state_file")
    local prev_git=$(jq -r ".tasks[$i].context.gitDiffSummary // \"\"" "$state_file")

    context+="### Task: $prev_name
**Status**: $prev_status
**Objective**: $prev_objective
"

    if [[ -n "$prev_files" && "$prev_files" != "null" ]]; then
      context+="**Files Changed**:
\`\`\`
$prev_files
\`\`\`
"
    fi

    if [[ -n "$prev_git" && "$prev_git" != "null" ]]; then
      context+="**Changes Summary**:
\`\`\`
$prev_git
\`\`\`
"
    fi

    context+="
---

"
  done

  echo "$context"
}

#######################################
# Prompt Injection
#######################################

# Inject dynamic task prompt for the next task
# Usage: inject_dynamic_task_prompt <task_index>
inject_dynamic_task_prompt() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local ralph_state="${HARNESS_RALPH_STATE}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1
  [[ -z "$ralph_state" ]] && return 1

  local task_name=$(jq -r ".tasks[$task_index].name // \"Task $task_index\"" "$state_file")
  local task_objective=$(jq -r ".tasks[$task_index].objective // .tasks[$task_index].prompt // \"Complete this task\"" "$state_file")
  local completion_promise=$(jq -r ".tasks[$task_index].completionPromise // \"TASK_COMPLETE\"" "$state_file")
  local total_tasks=$(jq -r '.tasks | length' "$state_file")

  # Get constraints
  local constraints_must_use=$(jq -r ".tasks[$task_index].constraints.must_use // [] | if length > 0 then \"- \" + (. | join(\"\n- \")) else \"None specified\" end" "$state_file")
  local constraints_must_not=$(jq -r ".tasks[$task_index].constraints.must_not_use // [] | if length > 0 then \"- \" + (. | join(\"\n- \")) else \"None specified\" end" "$state_file")
  local constraints_scope=$(jq -r ".tasks[$task_index].constraints.scope // \"No scope restrictions\"" "$state_file")

  # Get hints
  local hints_approach=$(jq -r ".tasks[$task_index].hints.suggested_approach // \"\"" "$state_file")
  local hints_files=$(jq -r ".tasks[$task_index].hints.relevant_files // [] | if length > 0 then \"- \" + (. | join(\"\n- \")) else \"\" end" "$state_file")

  # Get success criteria
  local success_files=$(jq -r ".tasks[$task_index].success_criteria.required_files // [] | if length > 0 then \"- \" + (. | join(\"\n- \")) else \"None specified\" end" "$state_file")
  local success_changes=$(jq -r ".tasks[$task_index].success_criteria.required_changes // [] | if length > 0 then \"- \" + (. | join(\"\n- \")) else \"None specified\" end" "$state_file")
  local success_validation=$(jq -r ".tasks[$task_index].success_criteria.validation_command // .tasks[$task_index].validation.command // \"None\"" "$state_file")

  # Build previous work context
  local previous_context=""
  if [[ $task_index -gt 0 ]]; then
    previous_context=$(build_previous_work_context "$task_index")
  fi

  # Build the dynamic prompt
  local dynamic_prompt="# Task Harness [$((task_index + 1))/$total_tasks]: $task_name

## Objective

$task_objective

## Constraints

**Must Use:**
$constraints_must_use

**Must Not Use:**
$constraints_must_not

**Scope:**
$constraints_scope"

  # Add hints if present
  if [[ -n "$hints_approach" && "$hints_approach" != "null" ]] || [[ -n "$hints_files" ]]; then
    dynamic_prompt+="

## Hints"

    if [[ -n "$hints_approach" && "$hints_approach" != "null" ]]; then
      dynamic_prompt+="

**Suggested Approach:**
$hints_approach"
    fi

    if [[ -n "$hints_files" ]]; then
      dynamic_prompt+="

**Relevant Files:**
$hints_files"
    fi
  fi

  # Add previous work context
  if [[ -n "$previous_context" ]]; then
    dynamic_prompt+="

## Previous Work Context

The following tasks have been completed. Use this context if helpful for your planning.

$previous_context"
  fi

  dynamic_prompt+="

## Success Criteria

**Required Files:**
$success_files

**Required Changes:**
$success_changes

**Validation Command:**
\`$success_validation\`

---

## Your Task

1. **Plan your approach** - Analyze the objective and decide HOW to accomplish it
2. **Execute your plan** - Implement the solution step by step
3. **Verify success criteria** - Ensure all criteria are met before completing
4. **Signal completion** - Output the completion promise when done

You are planning this task **in isolation**. Use previous work context if helpful,
but make your own decisions about the best approach.

---

## Completion Instructions

When this task is complete and ALL success criteria are met, output exactly:
\`\`\`
<promise>$completion_promise</promise>
\`\`\`

If you are blocked and cannot proceed, output:
\`\`\`
<promise>BLOCKED</promise>
\`\`\`"

  echo "$dynamic_prompt" > "$ralph_state" 2>/dev/null || true
  log_info "Injected dynamic planning prompt for task: $task_name"
}

# Inject retry prompt with error context
# Usage: inject_retry_prompt <task_index>
inject_retry_prompt() {
  local task_index=$1
  local state_file="${HARNESS_STATE_FILE}"
  local ralph_state="${HARNESS_RALPH_STATE}"

  [[ -z "$state_file" || ! -f "$state_file" ]] && return 1
  [[ -z "$ralph_state" ]] && return 1

  local task_name=$(jq -r ".tasks[$task_index].name // \"Task $task_index\"" "$state_file")
  local task_objective=$(jq -r ".tasks[$task_index].objective // .tasks[$task_index].prompt // \"Complete this task\"" "$state_file")
  local completion_promise=$(jq -r ".tasks[$task_index].completionPromise // \"TASK_COMPLETE\"" "$state_file")
  local retry_count=$(jq -r ".tasks[$task_index].retryCount // 0" "$state_file")
  local max_retries=$(jq -r '.maxRetries // 2' "$state_file")
  local last_error=$(jq -r ".tasks[$task_index].lastValidation.output // \"Unknown error\"" "$state_file")

  local retry_prompt="# Task Harness: $task_name (RETRY $retry_count/$max_retries)

## ⚠️ Previous Attempt Failed

The validation command failed with:
\`\`\`
$last_error
\`\`\`

Please analyze what went wrong and fix the issues.

---

## Original Objective

$task_objective

---

## Your Task

1. **Analyze the failure** - Understand what went wrong
2. **Plan your fix** - Decide how to address the issue
3. **Implement the fix** - Make the necessary changes
4. **Verify it works** - Test before signaling completion

---

## Completion Instructions

When this task is complete, output exactly:
\`\`\`
<promise>$completion_promise</promise>
\`\`\`

If you are blocked and cannot proceed, output:
\`\`\`
<promise>BLOCKED</promise>
\`\`\`"

  echo "$retry_prompt" > "$ralph_state" 2>/dev/null || true
  log_info "Injected retry prompt for task: $task_name (retry $retry_count)"
}
