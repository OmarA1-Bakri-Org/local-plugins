# Enterprise Deployment Guide

## Overview

This guide covers deploying the feature-todo plugin v2.1.0+ in enterprise environments with proper configuration, security validation, and operational considerations.

## Prerequisites

### Required
- Claude Code CLI (latest stable)
- TodoWrite/TodoRead tools available
- Read/Write/Edit/Grep/Glob tools available

### Optional (Recommended)
- **Ralph Wiggum Plugin**: For automated iteration loops
- **Serena MCP Server**: For intelligent code search

## Installation

### Step 1: Clone or Copy Plugin

```bash
# Option A: Copy to local plugins directory
cp -r feature-todo ~/.claude/plugins/local-plugins/

# Option B: Install from marketplace (when available)
/plugin install feature-todo@claude-code-marketplace
```

### Step 2: Verify Installation

```
/plugin list
# Should show: feature-todo v2.1.0
```

### Step 3: Run Security Tests

**REQUIRED before production use**

```
1. Review tests/security.test.md
2. Execute each test case
3. Verify ALL tests pass
4. Document results
```

## Configuration

### Default Configuration

The plugin works out-of-the-box with sensible defaults:

| Option | Default | Description |
|--------|---------|-------------|
| `maxFeatureNameLength` | 100 | Max characters in feature name |
| `maxIterations` | 50 | Max Ralph loop iterations |
| `requireSerena` | false | Fail if Serena unavailable |
| `requireRalph` | false | Fail if Ralph unavailable |
| `statePrefix` | "feature" | TodoWrite namespace prefix |
| `enableCheckpoints` | true | Enable recovery checkpoints |
| `verboseLogging` | false | Detailed error logging |

### Custom Configuration

Modify `plugin.json` configuration section:

```json
{
  "configuration": {
    "schema": {
      "maxFeatureNameLength": {
        "type": "integer",
        "default": 100,
        "minimum": 10,
        "maximum": 200
      },
      "statePrefix": {
        "type": "string",
        "default": "feature",
        "pattern": "^[a-zA-Z][a-zA-Z0-9_-]*$"
      }
    }
  }
}
```

### Environment Variables

Override configuration via environment:

```bash
export FEATURE_TODO_REQUIRE_SERENA=true
export FEATURE_TODO_REQUIRE_RALPH=true
export FEATURE_TODO_VERBOSE=true
```

## Deployment Modes

### Mode 1: Full Featured (Recommended)

**Requirements**: Ralph Wiggum + Serena MCP

```
Capabilities:
- Automated 12-stage workflow
- Intelligent code search
- Anti-duplication checks
- Full checkpoint/recovery
```

**Verification**:
```
/feature-todo:implement test-feature
# Should show:
# Ralph Wiggum: ✅ Available
# Serena MCP: ✅ Active
```

### Mode 2: Manual with Code Intelligence

**Requirements**: Serena MCP only

```
Capabilities:
- Manual stage execution
- Intelligent code search
- Anti-duplication checks
- Full checkpoint/recovery

Limitations:
- No automated iteration
- User runs each stage manually
```

**Verification**:
```
/feature-todo:implement test-feature
# Should show:
# Ralph Wiggum: ⚠️ Unavailable (manual mode)
# Serena MCP: ✅ Active
```

### Mode 3: Manual with Fallback Search

**Requirements**: Core tools only

```
Capabilities:
- Manual stage execution
- Grep/Glob code search
- Basic anti-duplication
- Full checkpoint/recovery

Limitations:
- No automated iteration
- Less intelligent code search
- May create more duplicates
```

**Verification**:
```
/feature-todo:implement test-feature
# Should show:
# Ralph Wiggum: ⚠️ Unavailable (manual mode)
# Serena MCP: ⚠️ Unavailable (Grep/Glob fallback)
```

## Operational Procedures

### Starting a New Feature

```
1. /feature-todo:implement feature-name
2. Plugin validates input
3. Dependency detection runs
4. Workflow begins (automated or manual)
```

### Resuming After Failure

```
1. /feature-todo:implement feature-name
2. Recovery detected automatically
3. Choose: Resume / Restart / Skip / Abort
4. Workflow continues from checkpoint
```

### Running Individual Stages

```
/feature-todo:stage 1 feature-name   # Planning
/feature-todo:stage 2 feature-name   # Architecture
...
/feature-todo:stage 12 feature-name  # Post-Deployment
```

### Checking Progress

```
/feature-todo:checklist feature-name
# Shows completed stages and current progress
```

## Monitoring

### TodoWrite State Patterns

Monitor these patterns for workflow health:

```
# Progress tracking
feature:[name]:stage:[n]:[stage-name]:completed

# Checkpoints
feature:[name]:checkpoint:stage-[n]:completed

# Errors (investigate these)
feature:[name]:error:stage-[n]:[error-code]

# Dependency status
feature:[name]:info:serena-available
feature:[name]:info:ralph-unavailable
```

### Health Indicators

| Pattern | Meaning |
|---------|---------|
| `checkpoint:stage-N:completed` | Stage N succeeded |
| `checkpoint:stage-N:failed` | Stage N failed - investigate |
| `checkpoint:stage-N:started` | Stage N in progress or hung |
| `error:stage-N:*` | Error occurred - check logs |

## Multi-User Considerations

### State Isolation

Each feature name creates an isolated workflow:

```
feature:user1-auth:*    # User 1's workflow
feature:user2-api:*     # User 2's workflow
```

### Namespace Collisions

Avoid same feature names across users:
- Use prefixes: `jsmith-auth`, `mlee-api`
- Use project codes: `proj123-auth`

### Concurrent Workflows

Multiple workflows can run simultaneously:
- Each has isolated state
- Checkpoints are independent
- Recovery is per-feature

## Backup and Recovery

### State Backup

TodoWrite state is the source of truth:

```
1. Export TodoWrite entries matching: feature:*
2. Store in version control or backup system
3. Restore by re-importing entries
```

### Checkpoint Recovery

If workflow interrupted:
1. Re-run `/feature-todo:implement feature-name`
2. Plugin detects existing checkpoints
3. Choose recovery option
4. Continue from last checkpoint

### Manual Cleanup

If state corrupted:

```
1. TodoWrite: Remove all feature:[name]:* entries
2. Restart workflow fresh
3. Document any lost work
```

## Troubleshooting Quick Reference

| Issue | Quick Fix |
|-------|-----------|
| "INVALID_INPUT error" | Remove special characters from feature name |
| "OUT_OF_RANGE error" | Stage must be 1-12 |
| "Ralph unavailable" | Install Ralph Wiggum or use manual mode |
| "Serena unavailable" | Start Serena MCP or continue with fallback |
| "Checkpoint failed" | Check TodoWrite for `error:` entries |
| "Stage stuck" | Check for `started` without `completed` |

See `TROUBLESHOOTING.md` for detailed solutions.

## Upgrade Procedures

### From v1.x to v2.1.0

**BREAKING CHANGES**:
1. Bash tool removed from allowed-tools
2. Input validation now strict
3. State namespacing pattern changed

**Upgrade Steps**:
1. Backup existing workflows
2. Complete any in-progress features
3. Install v2.1.0
4. Run security tests
5. Start new features with new version

### Version Compatibility

| Version | Compatible With | Notes |
|---------|-----------------|-------|
| v2.1.0 | Claude Code 2024+ | Current, recommended |
| v1.x | Legacy | Deprecated, security issues |

## Support

### Documentation
- `docs/SECURITY.md` - Security controls
- `docs/TROUBLESHOOTING.md` - Problem resolution
- `lib/*.md` - Technical specifications
- `tests/*.md` - Test suites

### Getting Help
1. Check troubleshooting guide
2. Review error logs in TodoWrite
3. Consult security documentation
4. Contact plugin maintainer
