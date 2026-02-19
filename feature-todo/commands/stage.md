---
description: Run a specific implementation stage (1-12)
argument-hint: [stage-number] [feature-name] [--project=name]
allowed-tools: ["Read", "Write", "Edit", "Grep", "Glob", "TodoWrite", "TodoRead", "Task", "SlashCommand", "Skill", "mcp__serena__activate_project", "mcp__serena__get_project_overview", "mcp__serena__find_symbol", "mcp__serena__get_symbol_details", "mcp__serena__search_code", "mcp__serena__get_file_tree", "mcp__serena__get_file_contents", "mcp__serena__find_references", "mcp__serena__get_implementations", "mcp__serena__get_type_hierarchy"]
---

# Run Implementation Stage

**Input:** $ARGUMENTS

---

## STEP 0: PARSE & VALIDATE

Parse: `[stage-number] [feature-name] [--project=name]`

**Validation:**
- Stage: Integer 1-12 (required)
- Feature: Letters, numbers, hyphens, underscores only (required)
- Project: Optional, defaults to `root`

**Errors:**
- Missing stage → "Usage: /feature-todo:stage 1 my-feature"
- Invalid stage → "Stage must be 1-12"
- Invalid feature name → "Use letters, numbers, hyphens, underscores only"

**Store:**
- `STAGE_NUMBER` (1-12)
- `FEATURE_NAME` (lowercase)
- `PROJECT_NAME` (default: root)

---

## STEP 1: INITIALIZE

1. Activate Serena: `mcp__serena__activate_project('[PROJECT_NAME]')`
   - If fails → use Grep/Glob fallback
2. Load skill: `feature-workflow`
3. Check TodoRead for `feature:[FEATURE_NAME]:stage:*`

**Warn if skipping stages** (but continue):
```
⚠️ Stages [X, Y] incomplete. Recommend completing first.
```

---

## STEP 2: EXECUTE STAGE

Follow feature-workflow skill guidance for the specific stage:

| Stage | Name | Key Actions |
|-------|------|-------------|
| 1 | Planning | /task-router, Explore agent, create 12 todos |
| 2 | Architecture | architecture-strategist, database-architect |
| 3 | Research | pattern-recognition-specialist, find reusable code |
| 4 | Setup | git branch, deps, migrations |
| 5 | Implementation | **SEARCH BEFORE CREATE**, backend/frontend agents |
| 6 | Testing | test-automator, security-sentinel, >80% coverage |
| 7 | Code Review | code-reviewer, verify no duplicates |
| 8 | Documentation | docs-architect, JSDoc, README |
| 9 | Deployment Prep | deployment-engineer, Docker, CI/CD |
| 10 | Pre-Deployment | deployment-verification-agent, staging |
| 11 | Deployment | Production release, health checks |
| 12 | Post-Deployment | observability-engineer, retrospective |

**CRITICAL for Stage 5:**
Before ANY new file:
```
mcp__serena__find_symbol('NameToCreate')
mcp__serena__search_code('description')
If exists → EXTEND, don't create
```

---

## STEP 3: COMPLETE

On success:
1. TodoWrite: Mark `feature:[FEATURE_NAME]:stage:[STAGE_NUMBER]` complete
2. Output:
```
✅ Stage [STAGE_NUMBER] Complete: [Stage Name]
Next: /feature-todo:stage [NEXT] [FEATURE_NAME]
```

On failure:
1. TodoWrite: `feature:[FEATURE_NAME]:error:stage-[STAGE_NUMBER]:[message]`
2. Output error and recovery steps
3. Do NOT mark complete
