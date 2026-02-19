# Plugin & Agent Reference

## How to Invoke

**Slash Commands:**
```
/plugin-name:command [args]
```

**Agents via Task Tool:**
```
Use Task tool with subagent_type="agent-name"
```

## By Stage

### Stage 1: Planning
| Type | Name | Invocation |
|------|------|------------|
| Command | task-router | `/task-router [feature]` |
| Agent | Explore | `Task subagent_type="Explore"` |
| Agent | repo-research-analyst | `Task subagent_type="repo-research-analyst"` |

### Stage 2: Architecture
| Type | Name | Invocation |
|------|------|------------|
| Agent | architecture-strategist | `Task subagent_type="architecture-strategist"` |
| Agent | database-architect | `Task subagent_type="database-architect"` |

### Stage 3: Research
| Type | Name | Invocation |
|------|------|------------|
| Agent | Explore (deep) | `Task subagent_type="Explore" thoroughness="deep"` |
| Agent | pattern-recognition-specialist | `Task subagent_type="pattern-recognition-specialist"` |
| Agent | framework-docs-researcher | `Task subagent_type="framework-docs-researcher"` |

### Stage 5: Implementation
| Type | Name | Invocation |
|------|------|------------|
| Agent | backend-architect | `Task subagent_type="backend-architect"` |
| Agent | frontend-developer | `Task subagent_type="frontend-developer"` |

### Stage 6: Testing
| Type | Name | Invocation |
|------|------|------------|
| Agent | test-automator | `Task subagent_type="test-automator"` |
| Agent | security-sentinel | `Task subagent_type="security-sentinel"` |
| Agent | performance-engineer | `Task subagent_type="performance-engineer"` |

### Stage 7: Code Review
| Type | Name | Invocation |
|------|------|------------|
| Agent | code-reviewer | `Task subagent_type="code-reviewer"` |
| Agent | code-simplicity-reviewer | `Task subagent_type="code-simplicity-reviewer"` |

### Stage 8: Documentation
| Type | Name | Invocation |
|------|------|------------|
| Agent | docs-architect | `Task subagent_type="docs-architect"` |

### Stage 9-10: Deployment
| Type | Name | Invocation |
|------|------|------------|
| Agent | deployment-engineer | `Task subagent_type="deployment-engineer"` |
| Agent | deployment-verification-agent | `Task subagent_type="deployment-verification-agent"` |
| Agent | data-migration-expert | `Task subagent_type="data-migration-expert"` |

### Stage 12: Post-Deployment
| Type | Name | Invocation |
|------|------|------------|
| Agent | observability-engineer | `Task subagent_type="observability-engineer"` |
| Agent | performance-oracle | `Task subagent_type="performance-oracle"` |

## Serena MCP Tools

| Tool | Purpose |
|------|---------|
| `mcp__serena__activate_project` | Activate for project (do first) |
| `mcp__serena__get_project_overview` | Project structure |
| `mcp__serena__find_symbol` | Find by name |
| `mcp__serena__search_code` | Semantic search |
| `mcp__serena__get_type_hierarchy` | Find base classes |
| `mcp__serena__find_references` | Find usages |
| `mcp__serena__get_file_tree` | File navigation |
| `mcp__serena__get_implementations` | Interface implementations |

## If Plugin Missing

If a plugin/agent is not available:
1. Document in TodoWrite that it was skipped
2. Perform the task manually
3. Continue to next step

The workflow should not block on missing optional plugins.

## Required vs Optional

**Required:**
- `ralph-wiggum` - For /feature-todo:implement automation
- Serena MCP - For codebase intelligence

**Optional (enhance workflow):**
- All agents listed above
- They provide specialized analysis but aren't blockers
