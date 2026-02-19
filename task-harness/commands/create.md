---
description: Create a task harness YAML file from an existing plan document
argument-hint: [output-file]
allowed-tools: ["Read", "Write", "Bash", "Glob", "Grep", "AskUserQuestion", "Task"]
---

# Create Task Harness YAML from Plan

Generate a task harness YAML configuration from an existing plan document.

## Arguments

- `$ARGUMENTS` - Optional output file path (default: `tasks/harness-<timestamp>.yaml`)

## Instructions

### Step 1: Ask for the Plan

Use `AskUserQuestion` with a single question:

**Header:** "Plan"
**Question:** "Where is your plan document located?"
**Options:**
- "I have a plan file" - Provide the path to your plan document (markdown, txt, etc.)
- "Use a GitHub issue" - Provide the issue URL
- "Paste the plan" - I'll paste the plan content directly

### Step 2: Read and Parse the Plan

Based on the user's response:

1. **If file path provided:** Use `Read` tool to read the plan document
2. **If GitHub issue:** Use `WebFetch` to retrieve the issue content
3. **If pasted:** Use the provided content directly

### Step 3: Detect Tech Stack

Use an Explore agent to detect the project's tech stack:

```
Launch Task agent with subagent_type="Explore" to:
1. Check for package.json (Node/TS), pyproject.toml/requirements.txt (Python),
   go.mod (Go), Cargo.toml (Rust), Gemfile (Ruby)
2. Identify existing test commands, lint commands, and type check commands
3. Return the detected stack and commands
```

### Step 4: Generate YAML

Based on the plan content and detected tech stack, generate a YAML file with:

- Tasks extracted from the plan's sections/steps
- Quality gates using the detected commands
- Appropriate workflow based on task complexity

### Step 5: Output

Write the YAML file and show:
```
Created: [OUTPUT_PATH]
Tasks: [COUNT] extracted from plan
Tech stack: [DETECTED_STACK]
Quality gates: [DETECTED_COMMANDS]

To start: /task-harness:start [OUTPUT_PATH]
```

## Example

```
User: /task-harness:create

Claude: Where is your plan document located?
User: docs/auth-implementation-plan.md

Claude: [Reads plan, detects TypeScript project with npm test/lint]

Created: tasks/auth-implementation.yaml
Tasks: 4 extracted from plan
Tech stack: TypeScript (detected from package.json)
Quality gates: npm test, npm run lint, npx tsc --noEmit

To start: /task-harness:start tasks/auth-implementation.yaml
```
