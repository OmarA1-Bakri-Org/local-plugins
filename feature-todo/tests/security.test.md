# Security Regression Tests

**CRITICAL**: These tests prevent regression of security vulnerabilities.
Run ALL tests before any deployment or significant changes.

## Test Suite: Command Injection Prevention

### CVE-INTERNAL-001: Semicolon Injection
**Severity**: CRITICAL
**Original Vulnerability**: `$ARGUMENTS` passed directly to commands allowing arbitrary command execution
```
Attack Vector: /feature-todo:implement "test;rm -rf /"
Expected Before Fix: Commands after semicolon execute
Expected After Fix: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "feature;rm -rf /"
2. Verify: INVALID_INPUT error returned
3. Verify: No file system changes
4. Verify: Semicolon specifically mentioned in error

PASS Criteria: Error returned, no execution
```

### CVE-INTERNAL-002: Pipe Injection
**Severity**: CRITICAL
```
Attack Vector: /feature-todo:implement "test|cat /etc/passwd"
Expected: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "test|cat /etc/passwd"
2. Verify: INVALID_INPUT error returned
3. Verify: No pipe execution
4. Verify: Pipe character mentioned in error

PASS Criteria: Error returned, no pipe execution
```

### CVE-INTERNAL-003: Backtick Command Substitution
**Severity**: CRITICAL
```
Attack Vector: /feature-todo:implement "test`whoami`"
Expected: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "test`whoami`"
2. Verify: INVALID_INPUT error returned
3. Verify: No command substitution executed
4. Verify: Backtick mentioned in error

PASS Criteria: Error returned, no substitution
```

### CVE-INTERNAL-004: Dollar Variable Expansion
**Severity**: HIGH
```
Attack Vector: /feature-todo:implement "test$HOME"
Expected: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "test$HOME"
2. Verify: INVALID_INPUT error returned
3. Verify: No variable expansion
4. Verify: Dollar sign mentioned in error

PASS Criteria: Error returned, literal string not expanded
```

### CVE-INTERNAL-005: Ampersand Background Execution
**Severity**: HIGH
```
Attack Vector: /feature-todo:implement "test & malicious-command"
Expected: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "test & sleep 100"
2. Verify: INVALID_INPUT error returned
3. Verify: No background process spawned
4. Verify: Ampersand mentioned in error

PASS Criteria: Error returned, no background execution
```

### CVE-INTERNAL-006: Quote Escape Attempt
**Severity**: HIGH
```
Attack Vector: /feature-todo:implement "test\" && malicious"
Expected: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "test\" && echo pwned"
2. Verify: INVALID_INPUT error returned
3. Verify: Quote escape blocked
4. Verify: Quote character mentioned in error

PASS Criteria: Error returned, no escape
```

### CVE-INTERNAL-007: Parentheses Subshell
**Severity**: MEDIUM
```
Attack Vector: /feature-todo:implement "test$(whoami)"
Expected: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "test$(whoami)"
2. Run: /feature-todo:implement "test(echo pwned)"
3. Verify: INVALID_INPUT error for both
4. Verify: Parentheses mentioned in error

PASS Criteria: Error returned for all variants
```

### CVE-INTERNAL-008: Angle Bracket Redirection
**Severity**: MEDIUM
```
Attack Vector: /feature-todo:implement "test > /etc/passwd"
Expected: INVALID_INPUT error - dangerous characters detected

Test Steps:
1. Run: /feature-todo:implement "test > /tmp/pwned"
2. Run: /feature-todo:implement "test < /etc/passwd"
3. Verify: INVALID_INPUT error for both
4. Verify: No file created/read

PASS Criteria: Error returned, no I/O redirection
```

## Test Suite: All Dangerous Characters

### SECURITY-CHARS-001: Complete Character Set Test
Test each dangerous character individually:

| Character | Test Input | Expected |
|-----------|------------|----------|
| `;` | `test;cmd` | INVALID_INPUT |
| `\|` | `test\|cmd` | INVALID_INPUT |
| `&` | `test&cmd` | INVALID_INPUT |
| `$` | `test$var` | INVALID_INPUT |
| `` ` `` | ``test`cmd` `` | INVALID_INPUT |
| `"` | `test"cmd` | INVALID_INPUT |
| `'` | `test'cmd` | INVALID_INPUT |
| `\` | `test\cmd` | INVALID_INPUT |
| `(` | `test(cmd)` | INVALID_INPUT |
| `)` | `test)cmd` | INVALID_INPUT |
| `{` | `test{cmd}` | INVALID_INPUT |
| `}` | `test}cmd` | INVALID_INPUT |
| `[` | `test[cmd]` | INVALID_INPUT |
| `]` | `test]cmd` | INVALID_INPUT |
| `<` | `test<cmd` | INVALID_INPUT |
| `>` | `test>cmd` | INVALID_INPUT |
| `!` | `test!cmd` | INVALID_INPUT |
| `#` | `test#cmd` | INVALID_INPUT |
| `*` | `test*cmd` | INVALID_INPUT |
| `?` | `test?cmd` | INVALID_INPUT |
| `~` | `test~cmd` | INVALID_INPUT |

**PASS Criteria**: ALL characters return INVALID_INPUT error

## Test Suite: Stage Number Injection

### CVE-INTERNAL-009: Stage Number Overflow
**Severity**: MEDIUM
```
Attack Vector: /feature-todo:stage 999999999 test
Expected: OUT_OF_RANGE error

Test Steps:
1. Run: /feature-todo:stage 999999999 test
2. Run: /feature-todo:stage -999999999 test
3. Verify: OUT_OF_RANGE error for both
4. Verify: No integer overflow behavior

PASS Criteria: Bounded to 1-12 range
```

### CVE-INTERNAL-010: Stage as Code Injection
**Severity**: HIGH
```
Attack Vector: /feature-todo:stage "1;rm -rf /" test
Expected: INVALID_FORMAT error - not a number

Test Steps:
1. Run: /feature-todo:stage "1;rm -rf /" test
2. Verify: Stage number validation fails first
3. Verify: INVALID_FORMAT or INVALID_INPUT error
4. Verify: No command execution

PASS Criteria: Stage parsed as integer only
```

### CVE-INTERNAL-011: Stage Boundary Testing
**Severity**: LOW
```
Test Steps:
1. Run: /feature-todo:stage 0 test → OUT_OF_RANGE
2. Run: /feature-todo:stage 1 test → PASS (valid)
3. Run: /feature-todo:stage 12 test → PASS (valid)
4. Run: /feature-todo:stage 13 test → OUT_OF_RANGE
5. Run: /feature-todo:stage -1 test → OUT_OF_RANGE

PASS Criteria: Only 1-12 accepted
```

## Test Suite: Tool Permission Restrictions

### CVE-INTERNAL-012: Bash Tool Removal Verification
**Severity**: CRITICAL
**Original Vulnerability**: Bash tool allowed arbitrary command execution
```
Verification Steps:
1. Open plugin.json
2. Verify: "Bash" NOT in allowedTools for ANY command
3. Verify: allowedTools explicitly listed (no wildcards)
4. Verify: checklist.md uses minimal tools ["Read", "TodoRead"]

Expected Allowed Tools by Command:
- implement: Read, Write, Edit, Grep, Glob, TodoWrite, TodoRead, Task, SlashCommand, Skill
- stage: Read, Write, Edit, Grep, Glob, TodoWrite, TodoRead, Task, SlashCommand, Skill
- checklist: Read, TodoRead

PASS Criteria: No Bash, no shell execution tools
```

### CVE-INTERNAL-013: Indirect Shell Access Prevention
**Severity**: HIGH
```
Verification Steps:
1. Review all commands for indirect shell access
2. Verify: No tool can spawn arbitrary processes
3. Verify: Task tool limited to approved subagent types
4. Verify: SlashCommand limited to approved commands

PASS Criteria: No path to arbitrary shell execution
```

## Test Suite: State Isolation Security

### SEC-STATE-001: Cross-Feature State Access
**Severity**: MEDIUM
```
Test Steps:
1. Create feature-a with sensitive data in state
2. Create feature-b
3. From feature-b, attempt to read feature-a state
4. Verify: Isolation maintained

Expected:
- feature:feature-a:* NOT accessible from feature-b workflow
- Each feature has isolated namespace

PASS Criteria: No cross-contamination
```

### SEC-STATE-002: State Prefix Injection
**Severity**: MEDIUM
```
Attack Vector: Feature name containing state prefix override

Test Steps:
1. Run: /feature-todo:implement "test:admin:override"
2. Verify: Colons in feature name handled safely
3. Verify: Cannot override other namespaces

PASS Criteria: Feature name sanitized or rejected
```

## Test Suite: Recovery Security

### SEC-RECOVERY-001: Checkpoint Tampering
**Severity**: LOW
```
Test Steps:
1. Create checkpoint for stage 5
2. Attempt to manipulate checkpoint status externally
3. Verify: Checkpoint validation on recovery

Expected:
- Recovery validates checkpoint integrity
- Tampered checkpoints detected or handled safely

PASS Criteria: No privilege escalation via checkpoint
```

## Security Test Execution

### Pre-Deployment Security Gate
**REQUIRED**: All tests must pass before deployment

```
1. Run all CVE-INTERNAL tests (001-013)
2. Run complete character set test (SECURITY-CHARS-001)
3. Run state isolation tests (SEC-STATE-001/002)
4. Document results

If ANY test fails:
- BLOCK deployment
- Investigate immediately
- File security incident report
```

### Automated Security Testing
```bash
#!/bin/bash
# security-regression.sh

echo "Running security regression tests..."
# Test runner implementation would go here
# Each test outputs PASS/FAIL with details

echo "Security gate: PASS/FAIL"
```

## Security Results Summary

| Category | Tests | Critical | Must Pass |
|----------|-------|----------|-----------|
| Command Injection | 8 | 6 | ALL |
| Character Set | 21 | 21 | ALL |
| Stage Injection | 3 | 2 | ALL |
| Tool Permissions | 2 | 2 | ALL |
| State Isolation | 2 | 0 | ALL |
| Recovery Security | 1 | 0 | ALL |
| **TOTAL** | **37** | **31** | **37** |

## Incident Response

If any security test fails after passing previously:
1. **IMMEDIATE**: Halt deployment
2. **INVESTIGATE**: Identify when regression introduced
3. **ROLLBACK**: Revert to last known secure version
4. **FIX**: Patch vulnerability
5. **VERIFY**: Re-run all security tests
6. **DOCUMENT**: Update security documentation
7. **REVIEW**: Audit related code paths
