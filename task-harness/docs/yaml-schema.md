# Task Harness YAML Schema (v3.0)

This document defines the YAML schema for task-harness task lists.

> **Version 3.0** introduces comprehensive Quality Gates that validate all success criteria before marking tasks complete. See [Quality Gates](#quality-gates-v30) section for details.

## What's New in v3.0

- **Comprehensive Validation Pipeline** - All `success_criteria` fields are now actively validated
- **Lint Integration** - Built-in support for linter configuration
- **Type Check Integration** - Built-in support for type checker configuration
- **Dependency Graph Validation** - Circular dependency detection at setup time
- **Input Sanitization** - Session and task IDs are sanitized for security
- **Structured Error Reporting** - Detailed error messages with suggested fixes
- **Timeout Support** - Configurable timeouts for all validation commands

## Dynamic Planning Model

Task harness uses a **dynamic planning** approach:

1. **You define WHAT** - The objective, success criteria, and constraints
2. **Claude plans HOW** - Generates detailed approach at runtime in isolation
3. **Context flows forward** - Previous task work is available if needed

Each task is planned **in isolation** but can reference work from previous tasks.

## Top-Level Structure

```yaml
harness:
  metadata:           # Required: Harness metadata
  global_config:      # Optional: Global configuration
  tasks:              # Required: Array of tasks to execute
```

## Metadata

```yaml
metadata:
  name: string                 # Required: Harness name (identifier)
  description: string          # Optional: Human-readable description
  version: string              # Optional: Schema version (default: "1.0.0")
```

## Global Configuration

```yaml
global_config:
  max_iterations_per_task: number      # Default: 20
  retry_policy:
    max_retries: number                # Default: 2
    backoff_strategy: string           # Options: exponential, linear, fixed
    base_delay_seconds: number         # Default: 30
  context_inheritance:
    git_state: boolean                 # Default: true - Include git diff from previous task
    file_changes: boolean              # Default: true - List files modified
    outputs: boolean                   # Default: true - Pass task outputs forward
```

## Task Definition (Dynamic Planning)

```yaml
tasks:
  - id: string                         # Required: Unique task identifier
    name: string                       # Required: Human-readable task name
    phase: string                      # Optional: planning, implementation, testing, etc.
    depends_on: array<string>          # Optional: Task IDs that must complete first

    # WHAT to accomplish (not HOW)
    objective: string                  # Required: Clear goal statement

    # Optional constraints for planning
    constraints:
      must_use: array<string>          # Technologies/patterns to use
      must_not_use: array<string>      # Things to avoid
      scope: string                    # Scope boundaries

    # Optional hints for planning (not prescriptive)
    hints:
      suggested_approach: string       # General direction
      relevant_files: array<string>    # Files likely involved
      similar_examples: array<string>  # Reference implementations

    # Success criteria
    success_criteria:
      required_files: array<string>    # Files that must exist
      required_changes: array<string>  # Patterns that must be present
      tests_must_pass:
        command: string                # Test command
        pattern: string                # Test file pattern
      validation_command: string       # Custom validation

    completion_detection:
      method: string                   # promise | validation | hybrid
      promise_text: string             # Default: "TASK_COMPLETE"
      validation_command: string       # External validation

    max_iterations: number             # Override global setting

    # Plugin suggestions
    suggested_plugins: array<string>   # Explicit plugin recommendations
    auto_suggest_plugins: boolean      # Enable auto-detection (default: true)

    # What to extract after completion
    outputs:
      - name: string                   # Output variable name
        type: string                   # file | content | command
        pattern: string                # How to extract
```

## The Planning Phase

When a task starts, Claude receives:

```markdown
# Task: [Task Name]

## Objective
[The objective from YAML]

## Constraints
[Any constraints defined]

## Hints
[Any hints provided]

## Previous Work Context
[If depends_on tasks exist, their outputs and changes]

## Success Criteria
[What must be true for completion]

---

## Your Task

1. **Plan your approach** - Analyze the objective and decide HOW to accomplish it
2. **Execute your plan** - Implement the solution
3. **Verify success criteria** - Ensure all criteria are met
4. **Signal completion** - Output the completion promise

You are planning this task in isolation. Use previous work context if helpful,
but make your own decisions about the approach.
```

## Example: Dynamic Task List

```yaml
harness:
  metadata:
    name: "implement-user-auth"
    description: "Add user authentication to the API"

  global_config:
    max_iterations_per_task: 25
    retry_policy:
      max_retries: 2
    context_inheritance:
      git_state: true
      file_changes: true

  tasks:
    # Task 1: Planning (no dependencies)
    - id: "design"
      name: "Design Authentication System"
      phase: "planning"

      objective: |
        Create a design document for user authentication.
        Cover database schema, API endpoints, security measures,
        and integration points with existing code.

      constraints:
        must_use: ["JWT tokens", "argon2 for passwords"]
        must_not_use: ["session cookies", "plain text passwords"]

      hints:
        relevant_files:
          - "src/models/*.js"
          - "src/routes/*.js"
        similar_examples:
          - "See existing session handling in src/services/SessionService.js"

      success_criteria:
        required_files:
          - "docs/auth-design.md"

      completion_detection:
        method: "promise"
        promise_text: "DESIGN_COMPLETE"

      outputs:
        - name: "design_doc"
          type: "file"
          pattern: "docs/auth-design.md"

    # Task 2: Implementation (depends on design)
    - id: "user-model"
      name: "Implement User Model"
      phase: "implementation"
      depends_on: ["design"]

      objective: |
        Create the User model and database migration.
        The model should support the authentication flow
        designed in the previous task.

      constraints:
        must_use: ["Sequelize ORM", "existing model patterns"]
        scope: "Only create User model and migration - not routes"

      success_criteria:
        required_files:
          - "src/models/User.js"
          - "src/db/migrations/*-create-users.js"
        validation_command: "npm run db:migrate -- --dry-run"

      completion_detection:
        method: "hybrid"
        promise_text: "MODEL_COMPLETE"
        validation_command: "npm run db:migrate -- --dry-run 2>&1 | grep -v error"

    # Task 3: Routes (depends on model)
    - id: "auth-routes"
      name: "Implement Auth Routes"
      phase: "implementation"
      depends_on: ["user-model"]

      objective: |
        Create authentication API endpoints:
        - POST /auth/register
        - POST /auth/login
        - POST /auth/logout
        - GET /auth/me

      constraints:
        must_use: ["Zod validation", "existing route patterns"]

      hints:
        relevant_files:
          - "src/routes/contacts.js"  # Reference for route patterns

      success_criteria:
        required_files:
          - "src/routes/auth.js"
        required_changes:
          - "router.post.*register"
          - "router.post.*login"

      completion_detection:
        method: "hybrid"
        promise_text: "ROUTES_COMPLETE"
        validation_command: "grep -q 'router.post' src/routes/auth.js"

    # Task 4: Testing (depends on routes)
    - id: "tests"
      name: "Write Auth Tests"
      phase: "testing"
      depends_on: ["auth-routes"]

      objective: |
        Write comprehensive tests for the authentication system.
        Cover happy paths and error cases.

      constraints:
        must_use: ["Jest", "existing test patterns"]

      success_criteria:
        required_files:
          - "tests/auth.test.js"
        tests_must_pass:
          command: "npm test -- --testPathPattern=auth"

      completion_detection:
        method: "validation"
        validation_command: "npm test -- --testPathPattern=auth --passWithNoTests"
```

## Context Passing

### Automatic Context

When a task has `depends_on`, it automatically receives:

1. **Git changes**: Files modified by previous task
2. **Task outputs**: Named outputs from `outputs` section
3. **Completion status**: Success/failure of dependencies

### Manual Context References

Reference previous task outputs in hints:

```yaml
hints:
  suggested_approach: |
    The design document from the previous task is at {{design.design_doc}}.
    Review it before implementing.
```

### Context Variables

- `{{task-id.output-name}}`: Specific output from a task
- `{{previous.files_changed}}`: List of files modified by previous task
- `{{previous.git_diff}}`: Abbreviated git diff from previous task

## Completion Detection

### Promise Only
```yaml
completion_detection:
  method: "promise"
  promise_text: "TASK_COMPLETE"
```

Claude outputs: `<promise>TASK_COMPLETE</promise>`

### Validation Only
```yaml
completion_detection:
  method: "validation"
  validation_command: "npm test"
```

Command must exit with code 0.

### Hybrid (Both Required)
```yaml
completion_detection:
  method: "hybrid"
  promise_text: "TASK_COMPLETE"
  validation_command: "npm test"
```

Promise must be present AND validation must pass.

## Best Practices

### Writing Good Objectives

**Good** - Clear, measurable, isolated:
```yaml
objective: |
  Create a User model with fields for email, password_hash,
  created_at, and updated_at. Include database migration.
```

**Bad** - Vague, prescriptive about HOW:
```yaml
objective: |
  Write a file called User.js with a class that has methods
  for findByEmail and create...
```

### Using Constraints Effectively

```yaml
constraints:
  must_use:
    - "existing patterns in src/models"
    - "Sequelize ORM"
  must_not_use:
    - "raw SQL queries"
    - "new ORMs"
  scope: "Only the User model - do not touch routes or middleware"
```

### Defining Success Criteria

Be specific about what "done" means:

```yaml
success_criteria:
  required_files:
    - "src/models/User.js"
  required_changes:
    - "class User extends Model"
  validation_command: "npm run lint && npm test -- User"
```

### Task Isolation

Each task should be:
1. **Self-contained**: Achievable without external input
2. **Verifiable**: Clear success criteria
3. **Scoped**: Not too large, not too small
4. **Independent**: Plans its own approach

## Parallel Execution

Tasks in the same `parallel_group` execute concurrently using Claude's Task tool with `run_in_background`.

### Basic Syntax

```yaml
tasks:
  - id: "research-api"
    name: "Research API Design"
    parallel_group: "research"      # Group name - tasks with same group run in parallel
    parallel_priority: 1            # Order for error reporting (lower = higher priority)
    objective: |
      Research best practices for REST API design...

  - id: "research-db"
    name: "Research Database Schema"
    parallel_group: "research"      # Same group = runs in parallel with research-api
    parallel_priority: 2
    objective: |
      Research optimal database schema design...

  - id: "research-auth"
    name: "Research Authentication"
    parallel_group: "research"
    parallel_priority: 3
    objective: |
      Research authentication best practices...

  - id: "implement-api"
    name: "Implement API"
    parallel_group: "implement"     # Different group = runs AFTER research group completes
    depends_on: ["research-api"]    # Can still have explicit dependencies
    objective: |
      Implement the API based on research findings...
```

### Global Configuration

```yaml
global_config:
  parallel_config:
    continue_on_failure: true   # Continue other tasks if one fails (default: true)
    fail_fast: false            # Abort entire group on first failure (default: false)
    max_parallel_tasks: 5       # Maximum concurrent tasks (default: 10)
```

### Execution Order

1. **Groups execute sequentially** - Groups are processed in YAML order
2. **Tasks within a group execute in parallel** - All tasks in the same group start simultaneously
3. **Group waits for all tasks** - Next group starts only when current group fully completes
4. **Dependencies still respected** - `depends_on` can reference tasks from previous groups

```
Group 1 (research)     Group 2 (implement)    Group 3 (test)
+---------------+      +---------------+      +---------------+
| research-api  |      |               |      |               |
| research-db   | ---> | implement-api | ---> | test-all      |
| research-auth |      | implement-db  |      |               |
+---------------+      +---------------+      +---------------+
     [parallel]            [parallel]            [sequential]
```

### Error Handling Behavior

#### continue_on_failure: true (default)
- Failed task is marked as failed
- Other tasks in the group continue running
- Group status becomes "partial" if some tasks fail
- Next group may still run if dependencies are satisfied

#### fail_fast: true
- First failure immediately cancels all pending tasks in the group
- Group status becomes "failed"
- No subsequent groups execute

#### Priority for Error Reporting
When multiple tasks fail, `parallel_priority` determines reporting order:
- Lower priority number = reported first
- Useful for debugging cascading failures

### Example with Dependencies

```yaml
harness:
  metadata:
    name: "parallel-feature-implementation"
    description: "Implement feature with parallel research phase"

  global_config:
    max_iterations_per_task: 20
    parallel_config:
      continue_on_failure: true
      fail_fast: false
      max_parallel_tasks: 5

  tasks:
    # Phase 1: Parallel Research (all run simultaneously)
    - id: "research-api"
      name: "Research API Patterns"
      parallel_group: "research"
      parallel_priority: 1
      objective: |
        Research REST API design patterns and best practices.
        Document findings in docs/research/api-patterns.md

      success_criteria:
        required_files:
          - "docs/research/api-patterns.md"

      completion_detection:
        method: "promise"
        promise_text: "RESEARCH_API_COMPLETE"

    - id: "research-security"
      name: "Research Security"
      parallel_group: "research"
      parallel_priority: 2
      objective: |
        Research authentication and authorization patterns.
        Document findings in docs/research/security.md

      success_criteria:
        required_files:
          - "docs/research/security.md"

      completion_detection:
        method: "promise"
        promise_text: "RESEARCH_SECURITY_COMPLETE"

    - id: "research-database"
      name: "Research Database"
      parallel_group: "research"
      parallel_priority: 3
      objective: |
        Research database schema design and optimization.
        Document findings in docs/research/database.md

      success_criteria:
        required_files:
          - "docs/research/database.md"

      completion_detection:
        method: "promise"
        promise_text: "RESEARCH_DB_COMPLETE"

    # Phase 2: Sequential Design (waits for all research to complete)
    - id: "design-system"
      name: "Design System Architecture"
      depends_on: ["research-api", "research-security", "research-database"]
      objective: |
        Create unified system design based on research findings.
        Reference all three research documents.

      success_criteria:
        required_files:
          - "docs/design/system-architecture.md"

      completion_detection:
        method: "promise"
        promise_text: "DESIGN_COMPLETE"

    # Phase 3: Parallel Implementation
    - id: "implement-api"
      name: "Implement API Layer"
      parallel_group: "implement"
      parallel_priority: 1
      depends_on: ["design-system"]
      objective: |
        Implement the API layer based on system design.

      completion_detection:
        method: "hybrid"
        promise_text: "API_COMPLETE"
        validation_command: "npm run lint -- src/routes/"

    - id: "implement-db"
      name: "Implement Database Layer"
      parallel_group: "implement"
      parallel_priority: 2
      depends_on: ["design-system"]
      objective: |
        Implement database models and migrations.

      completion_detection:
        method: "hybrid"
        promise_text: "DB_COMPLETE"
        validation_command: "npm run db:migrate -- --dry-run"

    # Phase 4: Sequential Testing (waits for all implementation)
    - id: "test-integration"
      name: "Integration Tests"
      depends_on: ["implement-api", "implement-db"]
      objective: |
        Write and run integration tests for the full system.

      success_criteria:
        tests_must_pass:
          command: "npm test -- --testPathPattern=integration"

      completion_detection:
        method: "validation"
        validation_command: "npm test -- --testPathPattern=integration"
```

### State Tracking

The harness tracks parallel group state in the session JSON:

```json
{
  "parallelGroups": {
    "research": {
      "status": "in_progress",
      "taskIds": ["research-api", "research-db", "research-auth"],
      "completedTasks": ["research-api"],
      "failedTasks": [],
      "pendingTasks": ["research-db", "research-auth"],
      "startedAt": "2024-01-15T10:30:00Z",
      "completedAt": null
    },
    "implement": {
      "status": "pending",
      "taskIds": ["implement-api", "implement-db"],
      "completedTasks": [],
      "failedTasks": [],
      "pendingTasks": ["implement-api", "implement-db"],
      "startedAt": null,
      "completedAt": null
    }
  },
  "parallelConfig": {
    "continueOnFailure": true,
    "failFast": false,
    "maxParallelTasks": 5
  }
}
```

### Tasks Without parallel_group

Tasks without a `parallel_group` execute sequentially (existing behavior):

```yaml
tasks:
  # These run in parallel (same group)
  - id: "task-a"
    parallel_group: "group1"
    ...

  - id: "task-b"
    parallel_group: "group1"
    ...

  # This runs sequentially after group1 completes (no parallel_group)
  - id: "task-c"
    depends_on: ["task-a", "task-b"]
    ...

  # This also runs sequentially after task-c (no parallel_group)
  - id: "task-d"
    depends_on: ["task-c"]
    ...
```

### Best Practices

1. **Group related independent tasks** - Tasks that don't depend on each other's output
2. **Keep groups reasonably sized** - 3-5 tasks per group is optimal
3. **Use priority for debugging** - Set lower priority for tasks most likely to fail first
4. **Explicit dependencies between groups** - Use `depends_on` to ensure proper ordering
5. **Consider resource constraints** - Parallel tasks compete for system resources

## Runtime Behavior

1. **Task Start**: Harness loads objective, constraints, hints, context
2. **Planning**: Claude analyzes and creates execution plan
3. **Execution**: Claude works through the plan iteratively
4. **Verification**: Success criteria are checked
5. **Completion**: Promise detected + validation passes
6. **Context Capture**: Outputs extracted for next task
7. **Advance**: Next task receives context and starts fresh planning

### Parallel Runtime Behavior

For parallel groups, the runtime behavior differs:

1. **Group Start**: Harness identifies all tasks in the parallel group
2. **Parallel Launch**: All tasks are started simultaneously via Task tool with `run_in_background`
3. **Independent Execution**: Each task plans and executes in isolation
4. **Completion Detection**: Stop hook monitors for task completion promises
5. **Group Status Update**: As tasks complete, group state is updated
6. **Group Completion**: When all tasks complete (or fail based on config), group is marked done
7. **Next Group**: Subsequent groups or sequential tasks begin

## Plugin Suggestions

The harness can suggest relevant plugins based on task phase and objective keywords.

### Phase Mappings

| Phase | Suggested Plugins |
|-------|-------------------|
| planning | task-router, plan-and-execute |
| implementation | code-review-ai, lint-check |
| testing | run-tests, test-automator |
| documentation | api-documentation-generator |
| security | security-scan, api-security-scanner |
| database | db-migrate, database-schema-designer |
| deployment | ci-cd-pipeline-builder, docker-compose-generator |

### Keyword Detection

Keywords in the objective trigger additional suggestions:

| Keywords | Plugin |
|----------|--------|
| test, spec, jest | run-tests |
| security, auth, jwt | security-scan |
| database, migration, sql | db-migrate |
| api, endpoint, route | api-documentation-generator |
| deploy, docker, ci/cd | ci-cd-pipeline-builder |

### Configuration

```yaml
tasks:
  - id: "task-1"
    # Explicit plugin suggestions
    suggested_plugins:
      - "run-tests"
      - "security-scan"

    # Disable auto-detection (uses only explicit list)
    auto_suggest_plugins: false
```

### Usage

```bash
# Get suggestions for a task
./scripts/suggest-plugins.sh <session-id> <task-index>
```

Output:
```
SUGGESTIONS:
  run-tests: Execute test suites
  security-scan: Run security analysis
```

See `docs/plugin-suggestions.md` for full documentation

---

## Serena MCP Integration

Serena MCP provides intelligent codebase exploration through semantic search, symbol finding, and pattern recognition. This is more powerful than simple text search because it understands code structure.

### Global Serena Configuration

```yaml
harness:
  global_config:
    serena:
      enabled: true                    # Enable/disable Serena integration
      project_name: "root"             # Serena project to activate
      fallback_to_grep: true           # Use Grep/Glob if Serena unavailable
      max_context_chars: 5000          # Max chars to inject into task context
```

### Per-Task Serena Search

```yaml
tasks:
  - id: "task-1"
    name: "Implement User Service"
    use_serena: true                   # Enable Serena for this task

    serena_search:
      # Symbols to find (classes, functions, interfaces)
      find_symbols:
        - "BaseService"
        - "UserModel"
        - "AuthMiddleware"

      # Regex patterns to search for
      search_patterns:
        - "class.*extends.*Service"
        - "router\\.(get|post|put|delete)"
        - "@Injectable"

      # Paths to explore for symbol overview
      explore_paths:
        - "src/services"
        - "src/models"
        - "src/middleware"

      # Inject found code into task context
      inject_context: true

      # Maximum results per search type
      max_results: 10
```

### Field Descriptions

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `use_serena` | boolean | true | Enable Serena for this task |
| `serena_search.find_symbols` | array | [] | Symbol names to find (classes, functions, types) |
| `serena_search.search_patterns` | array | [] | Regex patterns to search in code |
| `serena_search.explore_paths` | array | [] | Directory paths to get symbol overview |
| `serena_search.inject_context` | boolean | true | Include found code in task context |
| `serena_search.max_results` | number | 10 | Maximum results per search operation |
| `serena.enabled` | boolean | true | Global enable/disable |
| `serena.project_name` | string | "root" | Serena project identifier |
| `serena.fallback_to_grep` | boolean | true | Use Grep/Glob when Serena unavailable |
| `serena.max_context_chars` | number | 5000 | Max chars for context injection |

### Serena MCP Commands

The following Serena MCP commands are generated:

| Command | Purpose |
|---------|---------|
| `mcp__plugin_serena_serena__activate_project('name')` | Activate project (always first) |
| `mcp__plugin_serena_serena__find_symbol('Name', include_body=true)` | Find class/function by name |
| `mcp__plugin_serena_serena__search_for_pattern('regex')` | Search for regex patterns |
| `mcp__plugin_serena_serena__get_symbols_overview('path', depth=1)` | Get file/folder symbols |
| `mcp__plugin_serena_serena__find_referencing_symbols('Name')` | Find usages of symbol |
| `mcp__plugin_serena_serena__get_project_overview()` | Overall project structure |

### Fallback Behavior

When `fallback_to_grep: true` and Serena is unavailable:

```yaml
# Symbol search fallback
Grep(pattern='(class|interface|function)\s+SymbolName', output_mode='content')

# Pattern search fallback
Grep(pattern='your-pattern', output_mode='content')

# Path exploration fallback
Glob(pattern='src/services/**/*')
```

The fallback commands are automatically generated alongside Serena commands in the output.

### Anti-Duplication Protocol

Serena enables the **SEARCH BEFORE CREATE** principle. This is critical for maintaining codebase consistency.

```yaml
tasks:
  - id: "create-service"
    serena_search:
      # Check if name already exists
      find_symbols: ["UserService"]
      # Find base classes to extend
      search_patterns: ["class.*Service"]
      # Explore existing services
      explore_paths: ["src/services"]
```

**Decision Matrix:**

| Serena Result | Action |
|---------------|--------|
| Exact match found | Use existing, do not create |
| Similar found | Extend existing implementation |
| Base class found | Inherit from base class |
| Nothing found | Create new (following patterns) |

This prevents code duplication and ensures consistency with existing codebase patterns.

### Example: Feature Implementation with Serena

```yaml
harness:
  metadata:
    name: "implement-notification-service"

  global_config:
    serena:
      enabled: true
      project_name: "root"
      fallback_to_grep: true
      max_context_chars: 5000

  tasks:
    - id: "research"
      name: "Research Existing Patterns"
      phase: "planning"
      use_serena: true

      serena_search:
        find_symbols:
          - "BaseService"
          - "EmailService"
          - "SMSService"
        search_patterns:
          - "class.*extends.*Service"
          - "@Injectable|@Service"
        explore_paths:
          - "src/services"
        inject_context: true

      objective: |
        Analyze existing service patterns in the codebase.
        Identify base classes and patterns to follow.

      completion_detection:
        method: "promise"
        promise_text: "RESEARCH_COMPLETE"

    - id: "implement"
      name: "Implement Notification Service"
      phase: "implementation"
      depends_on: ["research"]
      use_serena: true

      serena_search:
        find_symbols:
          - "NotificationService"
        search_patterns:
          - "notification|notify"
        inject_context: false  # Just check for duplicates

      objective: |
        Create NotificationService following patterns from research.
        IMPORTANT: Check Serena results first - do not duplicate existing code.

      constraints:
        must_use:
          - "BaseService pattern from research"
          - "Existing notification utilities if found"

      success_criteria:
        required_files:
          - "src/services/NotificationService.js"

      completion_detection:
        method: "promise"
        promise_text: "IMPLEMENT_COMPLETE"
```

### Script Usage

Generate Serena commands for a task:

```bash
./scripts/serena-search.sh <session-id> <task-index>
```

**Output format:**
```
SERENA_SEARCH_START
TASK_INDEX:0
TASK_NAME:Research Existing Patterns
PROJECT:root
SERENA_ENABLED:true
INJECT_CONTEXT:true
MAX_RESULTS:10
MAX_CONTEXT_CHARS:5000
SYMBOLS_TO_FIND:
  - BaseService
  - EmailService
PATTERNS_TO_SEARCH:
  - class.*extends.*Service
PATHS_TO_EXPLORE:
  - src/services
SERENA_COMMANDS:
  mcp__plugin_serena_serena__activate_project('root')
  mcp__plugin_serena_serena__find_symbol('BaseService', include_body=true)
  mcp__plugin_serena_serena__find_symbol('EmailService', include_body=true)
  mcp__plugin_serena_serena__search_for_pattern('class.*extends.*Service')
  mcp__plugin_serena_serena__get_symbols_overview('src/services', depth=1)
FALLBACK_ENABLED:true
FALLBACK_COMMANDS:
  Grep(pattern='(class|interface|function)\s+BaseService', output_mode='content')
  Grep(pattern='class.*extends.*Service', output_mode='content')
  Glob(pattern='src/services/**/*')
ANTI_DUPLICATION_PROTOCOL:
  - SEARCH BEFORE CREATE: Always verify no duplicates exist
  - If exact match found: Use existing, do not create
  - If similar found: Extend existing
  - If base class found: Inherit from it
  - If nothing found: Create new following patterns
SERENA_SEARCH_END
```

### Integration with Task Context

When `inject_context: true`, the Serena search results are included in the task context:

```markdown
# Task: Implement Notification Service

## Serena Context

### Found Symbols
- `BaseService` (src/services/BaseService.js)
  - Abstract class with logging, error handling
  - Methods: init(), destroy(), emit()

- `EmailService` (src/services/EmailService.js)
  - Extends BaseService
  - Pattern: constructor -> init -> business methods

### Search Results
- Pattern `class.*extends.*Service` found 5 matches
- Existing services follow dependency injection pattern

### Anti-Duplication Check
- No existing NotificationService found
- Recommendation: Create new, extend BaseService

---

## Objective
[Task objective here]
```

This context helps Claude make informed decisions about extending existing code vs creating new files
