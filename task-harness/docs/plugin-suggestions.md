# Plugin Suggestions

Automatic plugin recommendations based on task phase and objective keywords.

## Phase Mappings

| Phase | Suggested Plugins |
|-------|-------------------|
| planning | task-router, plan-and-execute |
| implementation | code-review-ai, lint-check |
| testing | run-tests, test-automator |
| documentation | api-documentation-generator |
| security | security-scan, api-security-scanner |
| database | db-migrate, database-schema-designer |
| deployment | ci-cd-pipeline-builder, docker-compose-generator |

## Keyword Detection

| Keyword Pattern | Plugin |
|-----------------|--------|
| test, spec, jest, vitest, pytest | run-tests |
| security, auth, jwt, token | security-scan |
| database, migration, schema, sql | db-migrate |
| api, endpoint, route, swagger | api-documentation-generator |
| deploy, docker, kubernetes, ci/cd | ci-cd-pipeline-builder |
| review, refactor, optimize | code-review-ai |

## Usage

```bash
# Get suggestions for a specific task
./scripts/suggest-plugins.sh <session-id> <task-index>
```

Output:
```
SUGGESTIONS:
  run-tests: Execute test suites
  security-scan: Run security analysis
```

## YAML Configuration

### Explicit Suggestions

```yaml
tasks:
  - id: "task-1"
    suggested_plugins:
      - "run-tests"
      - "security-scan"
```

### Disable Auto-Detection

```yaml
tasks:
  - id: "task-1"
    auto_suggest_plugins: false
    suggested_plugins:
      - "custom-plugin"
```

## Adding Custom Mappings

Edit `scripts/suggest-plugins.sh`:

1. **Phase mapping** - Add case in `get_phase_plugins()`
2. **Keyword mapping** - Add grep pattern in `get_keyword_plugins()`

Example:
```bash
# In get_keyword_plugins()
if echo "$lower_obj" | grep -qE '\b(performance|benchmark|load)\b'; then
  plugins="${plugins}performance-testing-review:Run performance tests|"
fi
```
