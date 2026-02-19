# Integration Tests

End-to-end integration tests for feature-todo plugin workflows.

## Test Suite: Workflow Integration

### Test Case 1: Full Workflow Execution (Happy Path)
```
Preconditions:
- Ralph Wiggum available
- Serena MCP available

Steps:
1. Run: /feature-todo:implement test-feature
2. Wait for all 12 stages to complete
3. Verify TodoWrite state

Expected:
- feature:test-feature:stage:1:planning:completed
- feature:test-feature:stage:2:architecture:completed
- ... (all 12 stages completed)
- feature:test-feature:checkpoint:workflow:completed
```

### Test Case 2: Manual Mode Workflow (No Ralph)
```
Preconditions:
- Ralph Wiggum NOT available
- Serena MCP available

Steps:
1. Run: /feature-todo:implement test-feature
2. Verify manual mode activated
3. Run each stage manually: /feature-todo:stage 1-12 test-feature

Expected:
- feature:test-feature:info:ralph-unavailable (logged)
- Manual mode instructions displayed
- Each stage completes when run manually
```

### Test Case 3: Fallback Mode Workflow (No Serena)
```
Preconditions:
- Ralph Wiggum available
- Serena MCP NOT available

Steps:
1. Run: /feature-todo:implement test-feature
2. Verify Grep/Glob fallback activated
3. Complete workflow

Expected:
- feature:test-feature:info:serena-unavailable (logged)
- Fallback mode warning displayed
- Workflow completes using Grep/Glob
```

### Test Case 4: Full Degraded Mode (No Ralph, No Serena)
```
Preconditions:
- Ralph Wiggum NOT available
- Serena MCP NOT available

Steps:
1. Run: /feature-todo:implement test-feature
2. Verify both fallbacks activated
3. Run stages manually

Expected:
- feature:test-feature:info:ralph-unavailable (logged)
- feature:test-feature:info:serena-unavailable (logged)
- Workflow completes with reduced functionality
```

## Test Suite: Dependency Detection

### Test Case 5: Ralph Detection - Available
```
Setup: Ralph Wiggum plugin installed

Steps:
1. Run: /feature-todo:implement detect-test
2. Check dependency detection output

Expected:
- "Ralph Wiggum: ✅ Available" displayed
- Automated iteration enabled
- No fallback warning
```

### Test Case 6: Ralph Detection - Missing
```
Setup: Ralph Wiggum plugin NOT installed

Steps:
1. Run: /feature-todo:implement detect-test
2. Check dependency detection output

Expected:
- Dependency warning displayed
- Install instructions provided
- Manual mode instructions shown
```

### Test Case 7: Serena Detection - Active
```
Setup: Serena MCP server running

Steps:
1. Run: /feature-todo:implement serena-test
2. Check Serena activation

Expected:
- "Serena MCP: ✅ Active" displayed
- Project name shown
- Intelligent code search enabled
```

### Test Case 8: Serena Detection - Timeout
```
Setup: Serena MCP server not responding

Steps:
1. Run: /feature-todo:implement timeout-test
2. Wait for detection timeout

Expected:
- MCP_CONNECTION_FAILED error handled
- Grep/Glob fallback activated
- Workflow continues
```

## Test Suite: State Management

### Test Case 9: State Namespacing Isolation
```
Steps:
1. Run: /feature-todo:implement feature-a
2. Run: /feature-todo:implement feature-b (concurrent)
3. Verify state isolation

Expected:
- feature:feature-a:stage:* entries isolated
- feature:feature-b:stage:* entries isolated
- No cross-contamination of state
```

### Test Case 10: State Prefix Configuration
```
Setup: statePrefix = "custom"

Steps:
1. Run: /feature-todo:implement config-test
2. Verify state entries

Expected:
- custom:config-test:stage:* (uses custom prefix)
- NOT feature:config-test:stage:*
```

### Test Case 11: State Cleanup After Completion
```
Steps:
1. Run: /feature-todo:implement cleanup-test
2. Complete all stages
3. Check final state

Expected:
- Checkpoint history retained
- Workflow completion marker present
- No orphaned state entries
```

## Test Suite: Checkpoint/Recovery

### Test Case 12: Checkpoint Creation
```
Steps:
1. Run: /feature-todo:stage 5 checkpoint-test
2. Check TodoWrite after stage starts

Expected:
- feature:checkpoint-test:checkpoint:stage-5:started
- Timestamp recorded
```

### Test Case 13: Checkpoint After Success
```
Steps:
1. Run: /feature-todo:stage 5 checkpoint-test
2. Allow stage to complete
3. Check TodoWrite

Expected:
- feature:checkpoint-test:checkpoint:stage-5:completed
- Completion timestamp recorded
- Artifacts list if applicable
```

### Test Case 14: Checkpoint After Failure
```
Steps:
1. Trigger a stage failure (simulate)
2. Check TodoWrite

Expected:
- feature:test:checkpoint:stage-[N]:failed
- Error logged to feature:test:error:stage-[N]:*
- Recovery options displayed
```

### Test Case 15: Recovery Detection
```
Setup: Incomplete checkpoint exists from previous run

Steps:
1. Run: /feature-todo:implement recovery-test
2. Check recovery detection

Expected:
- Recovery detected message
- Last completed stage shown
- Failed/incomplete stage identified
- Recovery options presented (Resume, Restart, Skip, Abort)
```

### Test Case 16: Recovery - Resume
```
Setup: Stage 5 failed with checkpoint

Steps:
1. Run: /feature-todo:implement recovery-test
2. Select "Resume" option
3. Verify recovery

Expected:
- feature:recovery-test:checkpoint:stage-5:recovered
- Stage 5 execution resumes
- Continues from checkpoint
```

### Test Case 17: Recovery - Skip
```
Setup: Stage 5 failed with checkpoint

Steps:
1. Run: /feature-todo:implement skip-test
2. Select "Skip" option
3. Verify skip behavior

Expected:
- feature:skip-test:checkpoint:stage-5:skipped
- Reason logged
- Stage 6 begins
```

## Test Suite: Stage Transitions

### Test Case 18: Sequential Stage Execution
```
Steps:
1. Run: /feature-todo:implement seq-test
2. Monitor stage transitions

Expected:
- Stage 1 completes before Stage 2 starts
- No parallel stage execution
- Each stage checkpoint before next
```

### Test Case 19: Stage Dependency Validation
```
Steps:
1. Run: /feature-todo:stage 5 dep-test
2. Check if previous stages required

Expected:
- Warning if stage 1-4 not completed
- Or: auto-run prerequisites
- Stage 5 executes after dependencies met
```

### Test Case 20: Stage Re-execution
```
Setup: Stage 5 already completed

Steps:
1. Run: /feature-todo:stage 5 rerun-test
2. Verify re-run behavior

Expected:
- Warning about re-running completed stage
- Option to proceed or skip
- State updated if re-run proceeds
```

## Test Suite: Error Scenarios

### Test Case 21: Stage Execution Failure
```
Steps:
1. Trigger stage failure (mock)
2. Verify error handling

Expected:
- Error logged to TodoWrite
- Checkpoint marked failed
- User-friendly error message
- Recovery options displayed
- Next stage NOT started
```

### Test Case 22: Mid-Workflow Abort
```
Steps:
1. Start workflow
2. Abort during stage 6
3. Verify state

Expected:
- feature:test:checkpoint:aborted
- Last completed stage preserved
- Incomplete stage marked
- Recovery possible later
```

### Test Case 23: Configuration Error
```
Setup: Invalid configuration value

Steps:
1. Run: /feature-todo:implement config-error
2. Check validation

Expected:
- VALIDATION_ERROR displayed
- Invalid config key identified
- Suggested fix provided
```

## Test Execution

### Manual Test Procedure
```
1. Install plugin: /plugin install ./feature-todo
2. Configure test environment (mock dependencies if needed)
3. Run each test case sequentially
4. Document results in test-results.md
5. Report any failures
```

### Automated Test Framework
```
For CI/CD integration:
1. Mock Ralph Wiggum responses
2. Mock Serena MCP responses
3. Verify TodoWrite state programmatically
4. Generate test report
```

## Expected Results Summary

| Category | Tests | Critical | Notes |
|----------|-------|----------|-------|
| Workflow | 4 | Yes | End-to-end paths |
| Dependencies | 4 | Yes | Fallback behavior |
| State | 3 | Yes | Isolation critical |
| Checkpoint | 6 | Yes | Recovery critical |
| Transitions | 3 | No | Order enforcement |
| Errors | 3 | Yes | Graceful handling |

## Regression Markers

If any test fails after changes:
- Workflow tests: Check stage definitions and Ralph integration
- Dependency tests: Verify detection logic and fallbacks
- State tests: Check namespacing pattern
- Checkpoint tests: Verify checkpoint creation/reading
- Error tests: Review error handling patterns
