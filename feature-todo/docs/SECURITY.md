# Security Documentation

## Overview

The feature-todo plugin implements enterprise-grade security controls to prevent command injection, ensure input validation, and maintain workflow isolation.

## Security Architecture

### Defense in Depth

```
┌─────────────────────────────────────────────────────────────────┐
│                       Input Layer                                │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐   │
│  │ Empty Check  │─▶│ Char Filter  │─▶│ Length/Format Check  │   │
│  └──────────────┘  └──────────────┘  └──────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                     Execution Layer                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐   │
│  │ Tool Allow   │─▶│ State Isol.  │─▶│ Checkpoint Valid.    │   │
│  └──────────────┘  └──────────────┘  └──────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                     Output Layer                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐   │
│  │ Error Sanit. │─▶│ State Commit │─▶│ Audit Logging        │   │
│  └──────────────┘  └──────────────┘  └──────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

## Input Validation

### Validation Layers

1. **Presence Check**: Required fields must be non-empty
2. **Character Filter**: Dangerous characters blocked
3. **Length Check**: Maximum length enforced (default: 100)
4. **Format Check**: Must start with alphanumeric character

### Dangerous Characters

The following characters are **BLOCKED** in all user input:

```
; | & $ ` " ' \ ( ) { } [ ] < > ! # * ? ~
```

**Rationale**: These characters enable command injection, shell expansion, or process control manipulation.

### Validation Implementation

```markdown
## Input Validation (from lib/validation.md)

### Feature Name Schema
- Required: Yes
- Max Length: 100 (configurable)
- Allowed Characters: a-zA-Z0-9_-
- Must Start With: Letter or number
- Dangerous Characters: BLOCKED

### Stage Number Schema
- Required: Yes
- Type: Integer
- Range: 1-12 (inclusive)
- Invalid: 0, negative, >12, non-numeric
```

## Tool Restrictions

### Allowed Tools by Command

| Command | Allowed Tools | Restricted |
|---------|--------------|------------|
| implement | Read, Write, Edit, Grep, Glob, TodoWrite, TodoRead, Task, SlashCommand, Skill | Bash, Shell, Execute |
| stage | Read, Write, Edit, Grep, Glob, TodoWrite, TodoRead, Task, SlashCommand, Skill | Bash, Shell, Execute |
| checklist | Read, TodoRead | All others |

### Why Bash is Removed

The `Bash` tool allows arbitrary command execution. Combined with unsanitized `$ARGUMENTS`, this created a critical command injection vulnerability.

**Before** (vulnerable):
```markdown
## STEP 5
Use Bash to run tests for $ARGUMENTS
```

**After** (secure):
```markdown
## STEP 5
Feature name: [FEATURE_NAME] (validated)
Use Task tool to coordinate testing workflows
```

## State Isolation

### Namespacing Pattern

All state entries follow strict namespacing:

```
[statePrefix]:[featureName]:[type]:[identifier]
```

- **statePrefix**: Configurable, default "feature"
- **featureName**: User-provided (validated)
- **type**: stage, checkpoint, error, info, metric
- **identifier**: Stage number or specific identifier

### Isolation Guarantees

1. Feature workflows cannot access other feature state
2. State prefix prevents namespace collisions
3. Checkpoint data is feature-scoped
4. Error logs are isolated per feature

## Vulnerability History

### CVE-INTERNAL-001: Command Injection via $ARGUMENTS
- **Severity**: CRITICAL
- **Status**: FIXED in v2.1.0
- **Description**: `$ARGUMENTS` placeholder was passed directly to commands without validation, allowing shell metacharacter injection
- **Fix**: Input validation, dangerous character filtering, Bash tool removal

### CVE-INTERNAL-002: Unrestricted Tool Access
- **Severity**: HIGH
- **Status**: FIXED in v2.1.0
- **Description**: Commands had access to Bash tool enabling arbitrary command execution
- **Fix**: Explicit tool allowlists per command

### CVE-INTERNAL-003: Missing Stage Bounds Check
- **Severity**: MEDIUM
- **Status**: FIXED in v2.1.0
- **Description**: Stage numbers outside 1-12 range could cause undefined behavior
- **Fix**: Integer bounds checking with OUT_OF_RANGE error

## Security Configuration

### plugin.json Security Section

```json
{
  "security": {
    "inputValidation": "strict",
    "dangerousCharacters": "; | & $ ` \" ' \\ ( ) { } [ ] < > ! # * ? ~",
    "allowedTools": {
      "implement": ["Read", "Write", "Edit", "Grep", "Glob", "TodoWrite", "TodoRead", "Task", "SlashCommand", "Skill"],
      "stage": ["Read", "Write", "Edit", "Grep", "Glob", "TodoWrite", "TodoRead", "Task", "SlashCommand", "Skill"],
      "checklist": ["Read", "TodoRead"]
    }
  }
}
```

### Environment Variable Overrides

| Variable | Effect |
|----------|--------|
| `FEATURE_TODO_REQUIRE_SERENA` | Fail if Serena unavailable (vs fallback) |
| `FEATURE_TODO_REQUIRE_RALPH` | Fail if Ralph unavailable (vs fallback) |
| `FEATURE_TODO_VERBOSE` | Enable detailed error logging |

## Security Testing

### Required Tests

All deployments must pass:
1. Command injection tests (8 tests)
2. Character filter tests (21 tests)
3. Stage bounds tests (3 tests)
4. Tool restriction tests (2 tests)

See `tests/security.test.md` for complete test suite.

### Security Gate

```
Security Test Results:
- CVE-INTERNAL tests: PASS/FAIL
- Character set tests: PASS/FAIL
- Tool restriction tests: PASS/FAIL

Deployment: ALLOWED / BLOCKED
```

## Incident Response

### If Security Test Fails

1. **HALT** deployment immediately
2. **IDENTIFY** which test failed
3. **INVESTIGATE** root cause
4. **PATCH** vulnerability
5. **RETEST** all security tests
6. **DOCUMENT** incident

### Reporting Vulnerabilities

Report security issues to the plugin maintainer with:
- Description of vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if known)

## Compliance

### Security Standards Alignment

- OWASP Input Validation guidelines
- Principle of Least Privilege (tool restrictions)
- Defense in Depth (multiple validation layers)
- Secure by Default (strict mode enabled)

### Audit Trail

All workflow actions are logged to TodoWrite:
- Stage start/completion timestamps
- Error occurrences
- Checkpoint creation/recovery
- Dependency status

## Best Practices

### For Plugin Users

1. Do not modify allowed-tools lists
2. Use meaningful feature names (alphanumeric)
3. Monitor TodoWrite for error patterns
4. Run security tests after updates

### For Plugin Developers

1. Never pass user input directly to tools
2. Always validate before use
3. Maintain explicit tool allowlists
4. Log security-relevant events
5. Update security tests with changes
