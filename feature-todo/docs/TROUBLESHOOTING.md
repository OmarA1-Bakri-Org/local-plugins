# Troubleshooting Runbook

## Quick Diagnosis

### Error Code Reference

| Error Code | Category | Quick Fix |
|------------|----------|-----------|
| `MISSING_REQUIRED` | Validation | Provide required argument |
| `INVALID_INPUT` | Validation | Remove special characters |
| `INVALID_FORMAT` | Validation | Fix format (alphanumeric start) |
| `OUT_OF_RANGE` | Validation | Stage must be 1-12 |
| `DEPENDENCY_UNAVAILABLE` | Dependency | Install or accept fallback |
| `MCP_CONNECTION_FAILED` | Dependency | Check MCP server |
| `STAGE_FAILED` | Workflow | Check error details, retry |
| `CHECKPOINT_CORRUPT` | Workflow | Clear and restart |
| `STATE_INCONSISTENT` | Workflow | Check TodoWrite state |
| `TIMEOUT` | Workflow | Retry or break into smaller steps |

---

## Validation Errors

### MISSING_REQUIRED: Feature name not provided

**Symptoms**:
```
## Validation Error
**Error Code**: MISSING_REQUIRED
**Message**: Feature name is required
```

**Cause**: Command invoked without feature name argument.

**Solution**:
```
# Wrong
/feature-todo:implement

# Correct
/feature-todo:implement my-feature-name
```

---

### INVALID_INPUT: Dangerous characters detected

**Symptoms**:
```
## Validation Error
**Error Code**: INVALID_INPUT
**Field**: feature-name
**Message**: Feature name contains dangerous characters
**Details**: Found character `;` which is not allowed
```

**Cause**: Feature name contains shell metacharacters.

**Blocked Characters**:
```
; | & $ ` " ' \ ( ) { } [ ] < > ! # * ? ~
```

**Solution**:
```
# Wrong
/feature-todo:implement "my;feature"
/feature-todo:implement "test$HOME"
/feature-todo:implement "feature|name"

# Correct
/feature-todo:implement my-feature
/feature-todo:implement test-home
/feature-todo:implement feature-name
```

**Allowed Characters**: `a-z`, `A-Z`, `0-9`, `-`, `_`

---

### INVALID_FORMAT: Invalid feature name format

**Symptoms**:
```
## Validation Error
**Error Code**: INVALID_FORMAT
**Message**: Feature name must start with letter or number
```

**Cause**: Feature name starts with hyphen, underscore, or special character.

**Solution**:
```
# Wrong
/feature-todo:implement -my-feature
/feature-todo:implement _my_feature

# Correct
/feature-todo:implement my-feature
/feature-todo:implement a_my_feature
/feature-todo:implement 123feature
```

---

### OUT_OF_RANGE: Stage number invalid

**Symptoms**:
```
## Validation Error
**Error Code**: OUT_OF_RANGE
**Message**: Stage number must be between 1 and 12
**Details**: Received: 15
```

**Cause**: Stage number outside valid range.

**Solution**:
```
# Wrong
/feature-todo:stage 0 my-feature
/feature-todo:stage 13 my-feature
/feature-todo:stage -1 my-feature

# Correct
/feature-todo:stage 1 my-feature   # First stage
/feature-todo:stage 12 my-feature  # Last stage
```

**Valid Stages**: 1-12 (inclusive)

---

## Dependency Errors

### DEPENDENCY_UNAVAILABLE: Ralph Wiggum not found

**Symptoms**:
```
## Dependency Warning
**Missing**: ralph-wiggum plugin
**Impact**: Automated loop not available
```

**Cause**: Ralph Wiggum plugin not installed.

**Solutions**:

**Option A: Install Ralph Wiggum**
```
/plugin install ralph-wiggum@claude-code-marketplace
```

**Option B: Use Manual Mode**
```
# Run stages individually
/feature-todo:stage 1 my-feature
/feature-todo:stage 2 my-feature
... (repeat for stages 1-12)
```

**Note**: Manual mode is fully functional, just requires more user interaction.

---

### MCP_CONNECTION_FAILED: Serena MCP unavailable

**Symptoms**:
```
## Dependency Warning
**Missing**: Serena MCP server
**Impact**: Using Grep/Glob fallback
```

**Cause**: Serena MCP server not running or not responding.

**Solutions**:

**Option A: Start Serena MCP**
1. Check mcp_servers.json configuration
2. Start Serena MCP server
3. Restart Claude Code
4. Retry workflow

**Option B: Continue with Fallback**
The workflow automatically uses Grep/Glob for code search:
- Less intelligent search
- May create more duplicates
- Fully functional otherwise

---

## Workflow Errors

### STAGE_FAILED: Stage execution failed

**Symptoms**:
```
## Stage Error
**Error Code**: STAGE_FAILED
**Stage**: 5 (Implementation)
**Message**: Stage execution encountered an error
```

**Diagnosis Steps**:
1. Check TodoWrite for error details:
   ```
   feature:[name]:error:stage-5:*
   ```
2. Review checkpoint status:
   ```
   feature:[name]:checkpoint:stage-5:failed
   ```
3. Check for specific error messages

**Common Causes**:
- Code analysis failed
- File write error
- Tool execution issue

**Solutions**:
1. **Retry the stage**:
   ```
   /feature-todo:stage 5 my-feature
   ```
2. **Skip if non-critical**:
   - Choose "Skip" in recovery options
   - Continue with next stage
3. **Manual intervention**:
   - Complete stage tasks manually
   - Update TodoWrite state

---

### CHECKPOINT_CORRUPT: Checkpoint data unreadable

**Symptoms**:
```
## Workflow Error
**Error Code**: CHECKPOINT_CORRUPT
**Message**: Checkpoint data could not be parsed
```

**Cause**: TodoWrite entries corrupted or inconsistent.

**Solution**:
1. **Clear corrupted state**:
   - Remove all `feature:[name]:checkpoint:*` entries
   - Remove all `feature:[name]:stage:*` entries
2. **Restart workflow**:
   ```
   /feature-todo:implement my-feature
   ```
3. **Document lost work** if significant

---

### STATE_INCONSISTENT: State mismatch detected

**Symptoms**:
```
## Workflow Error
**Error Code**: STATE_INCONSISTENT
**Message**: TodoWrite state does not match expected workflow state
```

**Cause**: State entries modified externally or workflow interrupted unexpectedly.

**Diagnosis**:
```
# Check for orphaned entries
feature:[name]:checkpoint:stage-5:started  (no completed/failed)
feature:[name]:stage:5:*  (entries without checkpoint)
```

**Solution**:
1. **Identify inconsistency**:
   - List all `feature:[name]:*` entries
   - Check for started-but-not-finished stages
2. **Fix manually or clear state**:
   - Add missing completion entries
   - Or clear and restart

---

### TIMEOUT: Operation timed out

**Symptoms**:
```
## Workflow Error
**Error Code**: TIMEOUT
**Message**: Operation did not complete within expected time
```

**Cause**: Stage or operation took too long.

**Solutions**:
1. **Retry**:
   - Operation may succeed on retry
   - Network/system issues may be transient
2. **Break into smaller steps**:
   - Large operations can be split
   - Use `/feature-todo:stage` for granular control
3. **Check for blockers**:
   - Long-running MCP calls
   - Large file operations

---

## Recovery Scenarios

### Scenario: Workflow interrupted mid-stage

**Symptoms**:
- Claude Code session ended
- System restart occurred
- User interrupted workflow

**Recovery Steps**:
1. Run the implement command:
   ```
   /feature-todo:implement my-feature
   ```
2. Plugin detects incomplete state automatically
3. Choose recovery option:
   - **Resume**: Continue from checkpoint
   - **Restart Stage**: Clear stage and retry
   - **Skip**: Mark skipped, move on
   - **Abort**: Cancel workflow

---

### Scenario: Stage keeps failing

**Symptoms**:
- Same stage fails repeatedly
- Retry doesn't help

**Diagnosis**:
1. Check error logs:
   ```
   feature:[name]:error:stage-[N]:*
   ```
2. Review stage requirements
3. Check for external blockers

**Solutions**:
1. **Skip and continue**:
   - Some stages may be optional
   - Complete manually later
2. **Manual completion**:
   - Perform stage tasks manually
   - Update state to mark complete
3. **Investigate root cause**:
   - Check tool availability
   - Review codebase state

---

### Scenario: Need to restart from scratch

**Steps**:
1. **Clear all state** for the feature:
   - Remove `feature:[name]:*` entries from TodoWrite
2. **Start fresh**:
   ```
   /feature-todo:implement my-feature
   ```
3. **Document** what was lost if applicable

---

## Diagnostic Commands

### Check Feature Progress

```
TodoRead filter: feature:[name]:stage:*:completed
```

### Check for Failures

```
TodoRead filter: feature:[name]:error:*
TodoRead filter: feature:[name]:checkpoint:*:failed
```

### Check Current Stage

```
1. Find highest completed stage:
   feature:[name]:stage:[N]:*:completed
2. Next stage = N + 1
```

### Check Dependency Status

```
TodoRead filter: feature:[name]:info:*-available
TodoRead filter: feature:[name]:info:*-unavailable
```

---

## Preventive Measures

### Before Starting

1. **Validate feature name** - alphanumeric, hyphens, underscores only
2. **Check dependencies** - Ralph and Serena if needed
3. **Ensure clean state** - no conflicting previous runs

### During Workflow

1. **Monitor checkpoints** - stages should complete
2. **Watch for errors** - address promptly
3. **Don't interrupt** mid-stage if possible

### After Completion

1. **Verify all stages** - 12 stages should be complete
2. **Check for errors** - resolve any logged issues
3. **Document outcomes** - for future reference

---

## Getting Help

1. **Check this runbook** for common issues
2. **Review security docs** (`SECURITY.md`) for validation rules
3. **Check deployment guide** (`DEPLOYMENT.md`) for configuration
4. **Examine test files** for expected behavior
5. **Contact maintainer** for unresolved issues

---

## Runbook Version

- **Version**: 2.1.0
- **Last Updated**: Aligned with plugin v2.1.0
- **Covers**: All known error codes and recovery scenarios
