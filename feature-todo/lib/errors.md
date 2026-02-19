# Error Handling Patterns

Comprehensive error handling patterns for the feature-todo plugin.

## Error Categories

### 1. Validation Errors (4xx equivalent)
User input or configuration issues that can be fixed by the user.

| Code | Meaning |
|------|---------|
| `MISSING_REQUIRED` | Required field not provided |
| `INVALID_INPUT` | Input contains invalid characters or format |
| `INVALID_FORMAT` | Input doesn't match expected pattern |
| `OUT_OF_RANGE` | Numeric value outside valid range |

### 2. Dependency Errors (5xx equivalent - external)
Issues with external dependencies or services.

| Code | Meaning |
|------|---------|
| `DEPENDENCY_UNAVAILABLE` | Required dependency not found |
| `MCP_CONNECTION_FAILED` | MCP server connection failed |
| `PLUGIN_NOT_INSTALLED` | Required plugin not installed |
| `TIMEOUT` | Operation timed out |

### 3. Workflow Errors (5xx equivalent - internal)
Issues during workflow execution.

| Code | Meaning |
|------|---------|
| `STAGE_FAILED` | Stage execution failed |
| `CHECKPOINT_CORRUPT` | Checkpoint data unreadable |
| `STATE_INCONSISTENT` | TodoWrite state is inconsistent |
| `WORKFLOW_ABORTED` | Workflow was forcefully stopped |

## Error Response Format

### Standard Error Structure
```markdown
## [Error Type] Error

**Error Code**: [CODE]
**Field**: [field-name if applicable]
**Message**: [human-readable description]
**Details**: [additional context if available]

### Recovery Options
[List of possible actions to fix the error]

### Support
[Links or instructions for getting help]
```

### Example: Validation Error
```markdown
## Validation Error

**Error Code**: INVALID_INPUT
**Field**: feature-name
**Message**: Feature name contains dangerous characters that could cause security issues
**Details**: Found character `;` which is not allowed

### Recovery Options
1. Remove special characters from feature name
2. Use only letters, numbers, hyphens, and underscores
3. Example valid name: `my-feature-name`

### Usage
/feature-todo:implement my-feature-name
```

### Example: Dependency Error
```markdown
## Dependency Error

**Error Code**: MCP_CONNECTION_FAILED
**Service**: Serena MCP
**Message**: Could not connect to Serena MCP server

### Automatic Fallback
Switching to Grep/Glob fallback mode.
Code search will use pattern matching instead of intelligent symbol search.

### Manual Resolution (Optional)
1. Verify Serena MCP server is running
2. Check MCP configuration in mcp_servers.json
3. Restart Claude Code if needed

### Continuing
Workflow will proceed with reduced functionality.
```

## Error Logging to TodoWrite

### Log Format
```
[statePrefix]:[featureName]:error:[stage]:[error-code]:[summary]
```

### Examples
```
feature:user-auth:error:stage-5:STAGE_FAILED:implementation-error
feature:user-auth:error:validation:INVALID_INPUT:dangerous-chars
feature:user-auth:error:dependency:MCP_CONNECTION_FAILED:serena
```

### Verbose Logging (when enabled)
```
feature:user-auth:error:stage-5:details:[full error message]
feature:user-auth:error:stage-5:stack:[stack trace if available]
feature:user-auth:error:stage-5:timestamp:[ISO timestamp]
```

## Error Recovery Patterns

### Pattern 1: Retry with Backoff
For transient errors (timeouts, connection issues):
```markdown
1. Wait 2 seconds
2. Retry operation
3. If still fails, wait 4 seconds and retry
4. If still fails, fall back or abort
```

### Pattern 2: Graceful Degradation
For optional dependency failures:
```markdown
1. Log error to TodoWrite
2. Switch to fallback mode
3. Warn user about reduced functionality
4. Continue workflow
```

### Pattern 3: User Intervention
For unrecoverable errors:
```markdown
1. Log error to TodoWrite
2. Create checkpoint at current state
3. Output clear error message
4. Provide recovery options
5. Wait for user input
```

### Pattern 4: Abort with Cleanup
For critical failures:
```markdown
1. Log error to TodoWrite
2. Mark workflow as aborted
3. Output final status
4. Provide manual cleanup steps if needed
```

## Integration in Commands

### implement.md Error Handling
```markdown
## ERROR HANDLING

If any step fails unexpectedly:
1. Log the error to TodoWrite with prefix `feature:[FEATURE_NAME]:error:`
2. Attempt recovery if possible (retry, fallback)
3. If unrecoverable:
   - Create checkpoint at last successful stage
   - Output clear error message with recovery options
   - Do NOT continue to next stage
```

### stage.md Error Handling
```markdown
## ERROR HANDLING

If stage execution fails:
1. Log error: feature:[FEATURE_NAME]:error:stage-[N]:[error-summary]
2. Update checkpoint: feature:[FEATURE_NAME]:checkpoint:stage-[N]:failed
3. Output error message with:
   - What failed
   - Why it might have failed
   - Suggested recovery steps
4. Do NOT mark stage as complete
5. Suggest: /feature-todo:stage [N] [FEATURE_NAME] to retry
```

## Common Error Scenarios

### Scenario 1: Empty Feature Name
```markdown
**Trigger**: /feature-todo:implement (no argument)
**Error**: MISSING_REQUIRED
**Recovery**: Provide feature name
```

### Scenario 2: Invalid Characters
```markdown
**Trigger**: /feature-todo:implement my;feature
**Error**: INVALID_INPUT
**Recovery**: Remove semicolon, use: my-feature
```

### Scenario 3: Serena Unavailable
```markdown
**Trigger**: mcp__serena__activate_project fails
**Error**: MCP_CONNECTION_FAILED
**Recovery**: Automatic fallback to Grep/Glob
```

### Scenario 4: Ralph Not Installed
```markdown
**Trigger**: /ralph-loop not available
**Error**: PLUGIN_NOT_INSTALLED
**Recovery**: Switch to manual mode or install plugin
```

### Scenario 5: Stage Timeout
```markdown
**Trigger**: Stage takes too long
**Error**: TIMEOUT
**Recovery**: Checkpoint saved, retry with /feature-todo:stage
```

## Best Practices

1. **Never fail silently** - Always output error information
2. **Log to TodoWrite** - Enable debugging and auditing
3. **Provide recovery options** - Don't leave user stuck
4. **Use checkpoints** - Enable recovery from failures
5. **Graceful degradation** - Fallback when possible
6. **Clear error messages** - Tell user what happened and why
7. **Suggest next steps** - Guide user toward resolution
