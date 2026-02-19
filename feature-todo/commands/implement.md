---
description: Start feature implementation with Serena + Ralph loop
argument-hint: [feature-name] [--project=name]
allowed-tools: ["Read", "Write", "Edit", "Grep", "Glob", "TodoWrite", "TodoRead", "Task", "SlashCommand", "Skill", "mcp__serena__activate_project", "mcp__serena__get_project_overview", "mcp__serena__find_symbol", "mcp__serena__get_symbol_details", "mcp__serena__search_code", "mcp__serena__get_file_tree", "mcp__serena__get_file_contents", "mcp__serena__find_references", "mcp__serena__get_implementations", "mcp__serena__get_type_hierarchy"]
---

# Feature Implementation Workflow

**Input:** $ARGUMENTS

---

## STEP 0: PARSE ARGUMENTS

Parse feature name and optional project:
- Feature name: First argument (required)
- Project name: `--project=X` or default to `root`

Example inputs:
- `my-feature` → feature=my-feature, project=root
- `my-feature --project=helios` → feature=my-feature, project=helios

---

## STEP 1: VALIDATE INPUT

### 1.1 Check Required
If feature name empty → ERROR: "Feature name required. Usage: /feature-todo:implement my-feature"

### 1.2 Check Characters
If contains `; | & $ " ' \ ( ) { } [ ] < > ! # * ? ~` → ERROR: "Invalid characters. Use letters, numbers, hyphens, underscores only."

### 1.3 Check Length
If > 100 chars → ERROR: "Feature name too long (max 100)."

### 1.4 Sanitize
Store as `FEATURE_NAME` (lowercase).
Store project as `PROJECT_NAME`.

---

## STEP 2: START RALPH LOOP

Execute this command:

```
/ralph-loop "
FEATURE: [FEATURE_NAME]
PROJECT: [PROJECT_NAME]

## EVERY ITERATION - DO THESE FIRST:
1. mcp__serena__activate_project('[PROJECT_NAME]')
2. Use Skill tool → load 'feature-workflow'
3. TodoRead → check progress

## IF NO TODOS EXIST:
TodoWrite all 12 stages:
- feature:[FEATURE_NAME]:stage:01:planning
- feature:[FEATURE_NAME]:stage:02:architecture
- feature:[FEATURE_NAME]:stage:03:research
- feature:[FEATURE_NAME]:stage:04:setup
- feature:[FEATURE_NAME]:stage:05:implementation
- feature:[FEATURE_NAME]:stage:06:testing
- feature:[FEATURE_NAME]:stage:07:code-review
- feature:[FEATURE_NAME]:stage:08:documentation
- feature:[FEATURE_NAME]:stage:09:deployment-prep
- feature:[FEATURE_NAME]:stage:10:pre-deployment
- feature:[FEATURE_NAME]:stage:11:deployment
- feature:[FEATURE_NAME]:stage:12:post-deployment

## EXECUTE NEXT INCOMPLETE STAGE:
Follow guidance in feature-workflow skill.
Mark complete in TodoWrite when done.

## ANTI-DUPLICATION (BEFORE ANY NEW FILE):
- mcp__serena__find_symbol('NameToCreate')
- mcp__serena__search_code('description')
- If exists → EXTEND, don't create

## COMPLETION:
When ALL 12 stages complete:
<promise>FEATURE_COMPLETE</promise>
" --completion-promise "FEATURE_COMPLETE" --max-iterations 50
```

---

## FALLBACK: NO RALPH WIGGUM

If ralph-wiggum unavailable:

```
## Manual Mode

Run stages individually:
/feature-todo:stage 1 [FEATURE_NAME]
/feature-todo:stage 2 [FEATURE_NAME]
... etc

Track with TodoWrite.
View requirements: /feature-todo:checklist
```

---

## ERROR HANDLING

On failure:
1. Log to TodoWrite: `feature:[FEATURE_NAME]:error:[message]`
2. Attempt recovery
3. If unrecoverable, output clear next steps
