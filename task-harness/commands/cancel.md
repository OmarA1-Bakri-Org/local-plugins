---
description: Cancel an active task harness session
argument-hint: [session-id]
allowed-tools: ["Read", "Write", "Bash", "Glob", "Grep", "Skill"]
---

# Cancel Task Harness Session

Cancel an active task harness session.

## Arguments

- `$ARGUMENTS` - Optional session ID (if omitted, cancels current active session)

## Instructions

1. **Find active sessions** in `.claude/task-harness/sessions/` with status "running"

2. **If no session-id provided** and multiple active sessions exist, list them:
   ```
   Active sessions:
     1. session-id-1 (harness-name) - 2/5 tasks
     2. session-id-2 (harness-name) - 1/3 tasks

   Specify session ID: /task-harness:cancel <session-id>
   ```

3. **Update harness state** to cancelled:
   - Set status to "cancelled"
   - Set completedAt timestamp
   - Set finalMessage

4. **Cancel the ralph-loop**:
   ```
   /cancel-ralph
   ```

5. **Display summary**:
   ```
   Task Harness Cancelled
   ======================
   Session: <id>
   Progress: X/Y tasks completed
   Cancelled during: <task-name>

   To resume: /task-harness:resume <session-id>
   ```

## Example

```
/task-harness:cancel
/task-harness:cancel session-abc123
```
