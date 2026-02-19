# Enterprise Configuration

This file documents configurable options for the feature-todo plugin.

## Configuration Options

### maxFeatureNameLength
- **Type**: Integer
- **Default**: 100
- **Range**: 10-200
- **Description**: Maximum allowed length for feature names

### maxIterations
- **Type**: Integer
- **Default**: 50
- **Range**: 10-200
- **Description**: Maximum Ralph loop iterations before auto-stop to prevent runaway processes

### requireSerena
- **Type**: Boolean
- **Default**: false
- **Description**: If true, the workflow fails if Serena MCP is unavailable. If false, gracefully falls back to Grep/Glob.

### requireRalph
- **Type**: Boolean
- **Default**: false
- **Description**: If true, the workflow fails if Ralph Wiggum is unavailable. If false, falls back to manual stage execution.

### statePrefix
- **Type**: String
- **Default**: "feature"
- **Pattern**: ^[a-zA-Z][a-zA-Z0-9_-]*$
- **Description**: Prefix for TodoWrite state namespacing. Change to isolate different workflow types.

### enableCheckpoints
- **Type**: Boolean
- **Default**: true
- **Description**: Enable checkpoint/recovery for long-running workflows. Checkpoints are saved after each stage.

### verboseLogging
- **Type**: Boolean
- **Default**: false
- **Description**: Enable verbose error logging to TodoWrite for debugging.

## State Namespacing Pattern

All TodoWrite entries follow this pattern:
```
[statePrefix]:[featureName]:[type]:[identifier]
```

### Examples:
```
feature:user-auth:stage:1:planning          # Stage tracking
feature:user-auth:checkpoint:stage-5        # Checkpoint
feature:user-auth:error:stage-3:validation  # Error log
feature:user-auth:info:serena-unavailable   # Info log
```

### Type Values:
| Type | Purpose |
|------|---------|
| `stage` | Stage progress tracking |
| `checkpoint` | Recovery checkpoints |
| `error` | Error logs |
| `info` | Informational logs |
| `metric` | Performance metrics |

## Environment Variables

The plugin respects these environment variables if set:

| Variable | Description |
|----------|-------------|
| `FEATURE_TODO_REQUIRE_SERENA` | Override requireSerena config |
| `FEATURE_TODO_REQUIRE_RALPH` | Override requireRalph config |
| `FEATURE_TODO_VERBOSE` | Override verboseLogging config |

## Usage in Commands

Commands should read configuration from plugin.json and apply overrides:

```
1. Load plugin.json configuration schema
2. Apply environment variable overrides
3. Validate configuration values
4. Use validated config throughout workflow
```
