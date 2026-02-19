---
description: Resume a cancelled, failed, or blocked task harness session
argument-hint: <session-id> [--from-task N]
allowed-tools: ["Read", "Write", "Bash", "Glob", "Grep", "TodoWrite", "Skill"]
---

# Resume Task Harness Session

Resume a cancelled, failed, or blocked task harness session.

## Arguments

- `$ARGUMENTS` should contain:
  - `session-id` - Session to resume (required)
  - `--from-task N` - Override resume point to task N (optional)

## Instructions

1. **Parse arguments** to extract session-id and optional --from-task flag

2. **Validate session exists** in `.claude/task-harness/sessions/<session-id>.json`

3. **Check session is resumable** (status must be: cancelled, failed, or blocked)

4. **Find resume point**:
   - If `--from-task N` provided, use task N
   - Otherwise, find first task with status != "complete"

5. **Reset session state**:
   - Set status to "running"
   - Set current task to in_progress
   - Clear completedAt

6. **Build task prompt** with dynamic planning format

7. **Restart ralph-loop**:
   ```
   /ralph-loop "<task-prompt>" --completion-promise "<promise>"
   ```

8. **Display summary**:
   ```
   Task Harness Resumed
   ====================
   Session: <id>
   Resuming from: Task N - <task-name>
   ```

## Example

```
/task-harness:resume session-abc123
/task-harness:resume session-abc123 --from-task 3
```
