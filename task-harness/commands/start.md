---
description: Start a task harness session to execute sequential development tasks from a YAML file
argument-hint: [yaml-file] [--dry-run]
allowed-tools: ["Read", "Write", "Bash", "Glob", "Grep", "TodoWrite", "Skill", "AskUserQuestion", "SlashCommand"]
---

# Start Task Harness Session

Start a task harness session to execute sequential development tasks.

## Arguments

- `$ARGUMENTS` - Path to the YAML task list file (optional - wizard launches if not provided)
- `--dry-run` - Preview tasks without creating a session (validates and shows summary)

## Instructions

When invoked, follow these steps:

### Step 0: Check if YAML file provided

If `$ARGUMENTS` is empty or not provided, launch the interactive wizard:

```
If no YAML file is specified, invoke the /task-harness:create command to guide
the user through creating a task configuration interactively.

After the wizard completes and generates a YAML file, continue with step 1
using the generated file path.
```

**Example flow when no file provided:**
```
User: /task-harness:start

Claude: No YAML file specified. Let me help you create one interactively.
[Invokes /task-harness:create wizard]
[After wizard completes with output file]
Now starting execution with the generated file...
```

### Step 1: Validate YAML file exists
   ```bash
   if [[ ! -f "$ARGUMENTS" ]]; then
     echo "ERROR: YAML file not found: $ARGUMENTS"
     exit 1
   fi
   ```

### Step 2: Run setup script to initialize session state
   ```bash
   bash ~/.claude/plugins/local-plugins/task-harness/scripts/setup-task-harness.sh "$ARGUMENTS"
   ```

### Step 3: Read the generated state file

Read from `.claude/task-harness/sessions/` to get:
   - Session ID
   - First task details
   - Completion promise
   - **Workflow type** (new in v2.1)

### Step 4: Build the first task prompt

Use dynamic planning format:
   - Include objective, constraints, hints
   - Add completion instructions with promise text

### Step 5: Route to appropriate workflow

Based on task's workflow field:

   Read the workflow type from the state file:
   ```bash
   WORKFLOW=$(jq -r '.tasks[0].workflow // "ralph-loop"' "$STATE_FILE")
   ```

   **If workflow is "feature-todo" or "feature":**
   - Extract feature name from task name (convert to kebab-case)
   - Invoke: `/feature-todo:implement <feature-name>`
   - The feature-todo workflow handles its own 12-stage process and completion

   **If workflow is "plan-and-execute" or "plan-execute" or "iterative":**
   - Build comprehensive task context including objective, constraints, success criteria
   - Invoke: `/plan-and-execute "TASK: <task-name>\n\nOBJECTIVE:\n<objective>\n\nCONSTRAINTS:\n<constraints>\n\nSUCCESS CRITERIA:\n<success_criteria>"`
   - This workflow includes multi-agent critique and user approval

   **Default (ralph-loop or unspecified):**
   - Use the standard ralph-loop execution:
   ```
   /ralph-loop "<task-prompt>" --completion-promise "TASK_COMPLETE"
   ```

The task-harness stop hook will automatically detect task completion and advance to the next task. If `auto_commit` is enabled in the YAML, changes will be committed after each task.

## Workflow Types

| Workflow Value | Routes To | Use Case |
|----------------|-----------|----------|
| `feature-todo` or `feature` | `/feature-todo:implement` | New greenfield features |
| `plan-and-execute` or `iterative` | `/plan-and-execute` | Improvements, refactoring, bug fixes |
| `ralph-loop` or unspecified | `/ralph-loop` | Simple tasks, direct execution |

## YAML Configuration (v2.1)

```yaml
harness:
  global_config:
    workflow: "plan-and-execute"  # Default for all tasks

    on_task_complete:
      auto_commit: true
      commit_message_template: "feat({task_id}): {task_name}"

  tasks:
    - id: "feat-001"
      workflow: "feature-todo"  # Override: use 12-stage workflow
      # ...
```

## Agent Prompt Requirements

**CRITICAL: When spawning agents for task execution, prompts MUST be emphatic and unambiguous.**

### Required Prompt Template

When launching a Task agent to execute harness tasks, use this EXACT template:

```
You are executing Task Harness session [SESSION_ID] in [WORKTREE_PATH].

**YOUR MISSION: Complete ALL [TOTAL_TASKS] tasks sequentially. Do NOT stop early.**

Tasks to complete:
1. [TASK_1_NAME] - [TASK_1_OBJECTIVE_SUMMARY]
2. [TASK_2_NAME] - [TASK_2_OBJECTIVE_SUMMARY]
...

**EXECUTION RULES:**
1. Execute tasks IN ORDER from task 1 to task [TOTAL_TASKS]
2. For EACH task: Read objective → Implement solution → Output completion promise
3. After outputting a completion promise, IMMEDIATELY proceed to the next task
4. Do NOT stop until ALL [TOTAL_TASKS] tasks are complete
5. The session is ONLY complete when task [TOTAL_TASKS] outputs its completion promise

**COMPLETION PROMISES:**
- Task 1: Output "<promise>[TASK_1_PROMISE]</promise>" when done
- Task 2: Output "<promise>[TASK_2_PROMISE]</promise>" when done
...

**START NOW with Task 1: [TASK_1_NAME]**
```

### Forbidden Prompt Patterns

NEVER use ambiguous language like:
- ❌ "Make meaningful progress on..."
- ❌ "Complete at least X tasks..."
- ❌ "Work on the first few tasks..."
- ❌ "The task is complete when you've done enough..."

ALWAYS use explicit language like:
- ✅ "Complete ALL X tasks"
- ✅ "Do NOT stop until task X is done"
- ✅ "Execute tasks 1 through X sequentially"

## Example

```
# Start a harness session
/task-harness:start tasks/medium-priority-batch.yaml

# Preview tasks without starting (dry-run mode)
/task-harness:start tasks/auth-feature.yaml --dry-run
```

## Dry Run Output Example

```
========================================
DRY RUN - Task Harness Preview
========================================
File: tasks/auth-feature.yaml
Harness Name: implement-auth
Total Tasks: 3
Default Workflow: ralph-loop

Configuration:
  Max Retries: 2
  Max Iterations: 20
  Auto Commit: true
  Commit Template: feat({task_id}): {task_name}

Tasks to Execute:
----------------------------------------
 1. [design-auth] Design Authentication System
    Workflow: ralph-loop | Phase: planning
    Depends on: none
 2. [implement-auth] Implement Authentication
    Workflow: ralph-loop | Phase: implementation
    Depends on: design-auth
 3. [test-auth] Write Auth Tests
    Workflow: ralph-loop | Phase: testing
    Depends on: implement-auth

Quality Gates Summary:
----------------------------------------
  Tasks with tests: 1
  Tasks with lint: 0
  Tasks with typecheck: 0
  Tasks with validation_command: 2
  Tasks with required_files: 2

Dependency Graph:
----------------------------------------
  design-auth --> implement-auth
  implement-auth --> test-auth

========================================
Validation: PASSED
Ready to execute: /task-harness:start tasks/auth-feature.yaml
========================================
```
