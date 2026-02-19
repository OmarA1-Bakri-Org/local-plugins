# Checkpoint & Recovery System

This file defines the checkpoint/recovery mechanism for long-running workflows.

## Overview

Checkpoints provide:
1. **Persistence** - Save workflow state after each stage
2. **Recovery** - Resume from last successful checkpoint after failure
3. **Auditability** - Track workflow progress history

## Checkpoint Format

### TodoWrite Entry Pattern
```
[statePrefix]:[featureName]:checkpoint:stage-[N]:[status]
```

### Checkpoint States
| Status | Meaning |
|--------|---------|
| `started` | Stage execution began |
| `completed` | Stage finished successfully |
| `failed` | Stage failed with error |
| `skipped` | Stage intentionally skipped |
| `recovered` | Stage recovered from checkpoint |

### Checkpoint Data Structure
```
feature:[name]:checkpoint:stage-5:completed
feature:[name]:checkpoint:stage-5:timestamp:2024-01-15T10:30:00Z
feature:[name]:checkpoint:stage-5:duration:15m
feature:[name]:checkpoint:stage-5:artifacts:[list]
```

## Creating Checkpoints

### Before Stage Execution
```markdown
1. Write checkpoint: feature:[name]:checkpoint:stage-[N]:started
2. Record timestamp: feature:[name]:checkpoint:stage-[N]:started-at:[ISO-timestamp]
```

### After Stage Completion
```markdown
1. Update checkpoint: feature:[name]:checkpoint:stage-[N]:completed
2. Record timestamp: feature:[name]:checkpoint:stage-[N]:completed-at:[ISO-timestamp]
3. Record artifacts: feature:[name]:checkpoint:stage-[N]:artifacts:[files-created]
```

### On Stage Failure
```markdown
1. Update checkpoint: feature:[name]:checkpoint:stage-[N]:failed
2. Record error: feature:[name]:error:stage-[N]:[error-summary]
3. Record timestamp: feature:[name]:checkpoint:stage-[N]:failed-at:[ISO-timestamp]
4. Do NOT mark stage as complete
```

## Recovery Process

### Detecting Recovery Need
```markdown
## CHECK FOR EXISTING PROGRESS
1. TodoRead: feature:[FEATURE_NAME]:checkpoint:*
2. Find last checkpoint with status:completed
3. Find any checkpoint with status:failed or status:started

If failed/started checkpoint found:
  - Offer recovery options
  - User can resume or restart
```

### Recovery Options
```markdown
## Recovery Detected

**Feature**: [FEATURE_NAME]
**Last Completed**: Stage [N-1]
**Failed/Incomplete**: Stage [N]
**Error**: [error-summary if available]

**Options**:
1. **Resume** - Retry stage [N] from checkpoint
2. **Restart Stage** - Clear stage [N] state and retry
3. **Skip Stage** - Mark as skipped and proceed to [N+1]
4. **Abort** - Cancel workflow entirely

Choose option (1-4):
```

### Executing Recovery
```markdown
## RECOVERY: RESUME
1. Read last checkpoint data
2. Restore any saved state
3. Log: feature:[name]:checkpoint:stage-[N]:recovered
4. Continue stage execution

## RECOVERY: RESTART STAGE
1. Clear stage [N] checkpoint entries
2. Log: feature:[name]:checkpoint:stage-[N]:restarted
3. Execute stage from beginning

## RECOVERY: SKIP
1. Log: feature:[name]:checkpoint:stage-[N]:skipped
2. Log reason: feature:[name]:info:stage-[N]:skip-reason:[user-requested]
3. Proceed to stage [N+1]

## RECOVERY: ABORT
1. Log: feature:[name]:checkpoint:aborted
2. Log reason: feature:[name]:info:abort-reason:[user-requested]
3. Output final status and cleanup instructions
```

## Checkpoint Cleanup

### On Successful Workflow Completion
```markdown
After all 12 stages complete:
1. Keep checkpoint history for audit
2. Mark workflow complete: feature:[name]:checkpoint:workflow:completed
3. Record completion time
```

### Manual Cleanup (Optional)
```markdown
To clear all checkpoints for a feature:
1. TodoWrite: Remove all feature:[name]:checkpoint:* entries
2. Remove all feature:[name]:stage:* entries
3. Keep error logs for debugging if needed
```

## Integration Example

### stage.md Checkpoint Integration
```markdown
## STEP 3: EXECUTE STAGE (with checkpoints)

### 3.1 Pre-Execution Checkpoint
TodoWrite: feature:[FEATURE_NAME]:checkpoint:stage-[N]:started

### 3.2 Execute Stage Tasks
[Stage-specific actions here]

### 3.3 On Success
TodoWrite: feature:[FEATURE_NAME]:checkpoint:stage-[N]:completed
TodoWrite: feature:[FEATURE_NAME]:stage:[N]:[stage-name]:completed
Proceed to next stage or completion

### 3.4 On Failure
TodoWrite: feature:[FEATURE_NAME]:checkpoint:stage-[N]:failed
TodoWrite: feature:[FEATURE_NAME]:error:stage-[N]:[error-summary]
Output error with recovery options
Do NOT proceed to next stage
```

## Best Practices

1. **Always checkpoint before starting** - Enables detection of incomplete stages
2. **Record timestamps** - Helps with debugging and auditing
3. **Keep error details** - Log enough context to understand failures
4. **Offer clear recovery options** - Don't leave user stuck
5. **Preserve checkpoint history** - Useful for workflow auditing
6. **Clean up on completion** - Optional, but keeps state manageable

## Checkpoint Query Patterns

### Check Overall Progress
```
TodoRead filter: feature:[name]:checkpoint:stage-*:completed
Result: List of completed stages
```

### Check for Failures
```
TodoRead filter: feature:[name]:checkpoint:stage-*:failed
Result: List of failed stages with timestamps
```

### Get Current Stage
```
1. Find highest completed stage number
2. Next stage = highest + 1
3. If no completed stages, start at 1
```
