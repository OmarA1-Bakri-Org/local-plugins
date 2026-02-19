---
description: Check status of active or recent task harness sessions
argument-hint: [session-id]
allowed-tools: ["Read", "Bash", "Glob", "Grep"]
---

# Task Harness Status

Check status of active or recent task harness sessions.

## Arguments

- `$ARGUMENTS` - Optional session ID to check specific session

## Instructions

1. **Find session files** in `.claude/task-harness/sessions/`

2. **For each session**, read the JSON state and display:
   - Session ID and harness name
   - Status (running/completed/failed/cancelled)
   - Progress (X/Y tasks)
   - Current task name and status
   - Retry count and iterations

3. **Format output** with task summary:
   ```
   Task Harness Status
   ===================
   Session: <session-id>
   Harness: <harness-name>
   Status: <status>
   Progress: X/Y tasks

   Task Summary:
     [done] 1. Task Name
     [>>>>] 2. Current Task
     [....] 3. Pending Task
   ```

4. **If no sessions found**, display:
   ```
   No active or recent task harness sessions found.

   Start a new session with:
   /task-harness:start <yaml-file>
   ```

## Example

```
/task-harness:status
/task-harness:status my-session-id
```
