---
description: Validate a task harness YAML file before execution
argument-hint: <yaml-file>
allowed-tools: ["Read", "Bash", "Glob", "Grep"]
---

# Validate Task Harness YAML

Pre-validate a task harness YAML file to catch errors before starting execution.

## Arguments

- `$ARGUMENTS` - Path to the YAML task list file (required)

## Instructions

When invoked, perform comprehensive validation:

### Step 1: Validate File Exists

```bash
if [[ ! -f "$ARGUMENTS" ]]; then
  echo "ERROR: YAML file not found: $ARGUMENTS"
  exit 1
fi
```

### Step 2: Validate YAML Syntax

Use yq to check YAML is parseable:
```bash
if command -v yq &> /dev/null; then
  yq eval '.' "$ARGUMENTS" > /dev/null 2>&1 || {
    echo "ERROR: Invalid YAML syntax"
    exit 1
  }
fi
```

### Step 3: Validate Schema Structure

Check required fields exist:
```bash
# Check harness.metadata.name exists
NAME=$(yq -r '.harness.metadata.name // ""' "$ARGUMENTS")
if [[ -z "$NAME" || "$NAME" == "null" ]]; then
  echo "WARNING: Missing harness.metadata.name"
fi

# Check tasks array exists and is non-empty
TASK_COUNT=$(yq -r '.harness.tasks | length' "$ARGUMENTS")
if [[ "$TASK_COUNT" -eq 0 ]]; then
  echo "ERROR: No tasks defined in harness.tasks"
  exit 1
fi
```

### Step 4: Validate Each Task

For each task, check:
- `id` is present and unique
- `name` is present
- `objective` or `prompt` is present
- `completion_detection.promise_text` or default exists

```bash
# Check for duplicate task IDs
DUPLICATE_IDS=$(yq -r '.harness.tasks[].id' "$ARGUMENTS" | sort | uniq -d)
if [[ -n "$DUPLICATE_IDS" ]]; then
  echo "ERROR: Duplicate task IDs found: $DUPLICATE_IDS"
  exit 1
fi

# Check each task has required fields
for i in $(seq 0 $((TASK_COUNT - 1))); do
  TASK_ID=$(yq -r ".harness.tasks[$i].id // \"\"" "$ARGUMENTS")
  TASK_NAME=$(yq -r ".harness.tasks[$i].name // \"\"" "$ARGUMENTS")
  TASK_OBJ=$(yq -r ".harness.tasks[$i].objective // .harness.tasks[$i].prompt // \"\"" "$ARGUMENTS")

  if [[ -z "$TASK_ID" ]]; then
    echo "ERROR: Task $i missing 'id' field"
  fi
  if [[ -z "$TASK_NAME" ]]; then
    echo "WARNING: Task $TASK_ID missing 'name' field"
  fi
  if [[ -z "$TASK_OBJ" ]]; then
    echo "WARNING: Task $TASK_ID missing 'objective' or 'prompt' field"
  fi
done
```

### Step 5: Validate Dependency Graph

Check for circular dependencies and invalid references:
```bash
# Extract all task IDs
ALL_IDS=$(yq -r '.harness.tasks[].id' "$ARGUMENTS")

# Check each dependency reference exists
for i in $(seq 0 $((TASK_COUNT - 1))); do
  TASK_ID=$(yq -r ".harness.tasks[$i].id" "$ARGUMENTS")
  DEPS=$(yq -r ".harness.tasks[$i].depends_on // [] | .[]" "$ARGUMENTS" 2>/dev/null)

  while IFS= read -r dep; do
    [[ -z "$dep" ]] && continue
    if ! echo "$ALL_IDS" | grep -qx "$dep"; then
      echo "ERROR: Task '$TASK_ID' references non-existent dependency: '$dep'"
    fi
  done <<< "$DEPS"
done

# Run the setup script in dry-run mode to check for cycles
bash ~/.claude/plugins/local-plugins/task-harness/scripts/setup-task-harness.sh "$ARGUMENTS" --dry-run 2>&1 | grep -i "error\|warning"
```

### Step 6: Validate Success Criteria Commands

Check that validation commands are syntactically valid:
```bash
for i in $(seq 0 $((TASK_COUNT - 1))); do
  TASK_ID=$(yq -r ".harness.tasks[$i].id" "$ARGUMENTS")
  VAL_CMD=$(yq -r ".harness.tasks[$i].success_criteria.validation_command // \"\"" "$ARGUMENTS")
  TEST_CMD=$(yq -r ".harness.tasks[$i].success_criteria.tests_must_pass.command // .harness.tasks[$i].success_criteria.tests_must_pass // \"\"" "$ARGUMENTS")

  # Just check command is not obviously malformed (not empty string with spaces)
  if [[ -n "$VAL_CMD" && "$VAL_CMD" != "null" ]]; then
    echo "INFO: Task '$TASK_ID' has validation command"
  fi
  if [[ -n "$TEST_CMD" && "$TEST_CMD" != "null" ]]; then
    echo "INFO: Task '$TASK_ID' has test command"
  fi
done
```

### Step 7: Display Validation Report

Format output as a clear report:

```
YAML Validation Report
======================
File: tasks/my-feature.yaml
Status: VALID / INVALID

Metadata:
  Name: implement-auth-feature
  Tasks: 5

Task Summary:
  ✓ plan-auth - Design Authentication System
  ✓ implement-user-model - Implement User Model
  ✓ implement-auth-routes - Implement Auth Routes
  ✓ write-auth-tests - Write Authentication Tests
  ✓ update-docs - Update API Documentation

Dependency Graph:
  plan-auth → (none)
  implement-user-model → plan-auth
  implement-auth-routes → implement-user-model
  write-auth-tests → implement-auth-routes
  update-docs → write-auth-tests
  Status: Valid (no cycles detected)

Quality Gates:
  Tasks with tests: 1
  Tasks with lint: 0
  Tasks with typecheck: 0
  Tasks with validation_command: 2

Warnings:
  - Task 'plan-auth' has no validation command

Errors:
  (none)

Ready to start: /task-harness:start tasks/my-feature.yaml
```

## Example

```
User: /task-harness:validate tasks/auth-implementation.yaml

Result:
YAML Validation Report
======================
File: tasks/auth-implementation.yaml
Status: VALID

Metadata:
  Name: implement-auth-feature
  Tasks: 5

...

Ready to start: /task-harness:start tasks/auth-implementation.yaml
```

## Error Examples

```
User: /task-harness:validate tasks/broken.yaml

Result:
YAML Validation Report
======================
File: tasks/broken.yaml
Status: INVALID

Errors:
  - Task 'implement' references non-existent dependency: 'design'
  - Duplicate task ID found: 'test'
  - Task 3 missing required 'id' field

Fix these errors before starting the harness.
```
