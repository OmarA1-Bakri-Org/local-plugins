# Dependency Detection System

This file defines patterns for detecting and handling plugin dependencies.

## Dependency Types

### 1. Required Dependencies
Must be present for the plugin to function. Failure to detect causes workflow abort.

### 2. Optional Dependencies
Enhance functionality but have fallbacks. Absence triggers graceful degradation.

## Dependency Manifest

```json
{
  "optional": {
    "ralph-wiggum": {
      "type": "plugin",
      "detection": "Check if /ralph-loop command exists",
      "fallback": "Manual stage execution",
      "impact": "No automated iteration - user must run stages manually"
    },
    "serena": {
      "type": "mcp-server",
      "detection": "Call mcp__serena__activate_project and check for error",
      "fallback": "Grep/Glob file search",
      "impact": "Less intelligent code search - may create duplicates"
    }
  }
}
```

## Detection Patterns

### Ralph Wiggum Plugin Detection

**Detection Method:**
1. Attempt to verify `/ralph-loop` command availability
2. Check for plugin in installed plugins list

**Success Response:**
```
Ralph Wiggum: ✅ Available
Mode: Automated iteration enabled
```

**Failure Response:**
```
## Dependency Warning
**Missing**: ralph-wiggum plugin
**Impact**: Automated loop not available
**Install**: /plugin install ralph-wiggum@claude-code-marketplace
**Alternative**: Use /feature-todo:stage [1-12] to run stages manually
```

**Fallback Behavior:**
- Switch to manual mode
- Output stage-by-stage instructions
- Track progress in TodoWrite same as automated mode

### Serena MCP Detection

**Detection Method:**
1. Call `mcp__serena__activate_project("root")`
2. Check for error response or timeout

**Success Response:**
```
Serena MCP: ✅ Active
Project: [project-name]
Mode: Intelligent code search enabled
```

**Failure Response:**
```
## Dependency Warning
**Missing**: Serena MCP server
**Impact**: Using Grep/Glob fallback - reduced code intelligence
**Note**: Anti-duplication checks will use pattern matching instead
```

**Fallback Behavior:**
Replace Serena calls with equivalents:

| Serena Call | Fallback |
|-------------|----------|
| `find_symbol("Name")` | `Grep("class Name\|function Name\|interface Name")` |
| `search_code("pattern")` | `Grep("pattern")` |
| `get_project_overview()` | `Glob("**/*.{ts,js,py,md}")` + tree analysis |
| `get_file_tree()` | `Glob("**/*")` |
| `get_type_hierarchy("Base")` | `Grep("extends Base\|implements Base")` |
| `find_references("Name")` | `Grep("Name")` |

## Dependency Status Tracking

Log dependency status to TodoWrite:

```
[statePrefix]:[featureName]:info:ralph-available
[statePrefix]:[featureName]:info:ralph-unavailable
[statePrefix]:[featureName]:info:serena-available
[statePrefix]:[featureName]:info:serena-unavailable
```

## Integration in Commands

### implement.md Pattern

```markdown
## STEP 1: DEPENDENCY CHECK

### 1.1 Check Ralph Wiggum
Attempt to verify ralph-wiggum availability.
If unavailable:
- Log: feature:[FEATURE_NAME]:info:ralph-unavailable
- Switch to manual mode
- Output manual workflow instructions

### 1.2 Check Serena MCP
Call: mcp__serena__activate_project("root")
If fails or times out:
- Log: feature:[FEATURE_NAME]:info:serena-unavailable
- Continue with Grep/Glob fallback
- Warn user about reduced code intelligence
```

### stage.md Pattern

```markdown
## STEP 1: ACTIVATE SERENA (with fallback)

Try to activate Serena MCP:
mcp__serena__activate_project("root")

If Serena fails or is unavailable:
- Log: "Serena MCP unavailable, using Grep/Glob fallback"
- Continue with Grep/Glob for all code searches
- Note in TodoWrite: feature:[FEATURE_NAME]:info:serena-unavailable
```

## Best Practices

1. **Always check dependencies before main workflow**
2. **Log dependency status to TodoWrite** for debugging
3. **Provide clear user feedback** about degraded mode
4. **Document fallback behavior** in output
5. **Never fail silently** - always inform user of limitations
