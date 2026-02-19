# Task Harness Tests

Automated tests for the task-harness plugin using [bats-core](https://github.com/bats-core/bats-core).

## Prerequisites

Install bats-core:

```bash
# macOS
brew install bats-core

# Ubuntu/Debian
sudo apt-get install bats

# npm (cross-platform)
npm install -g bats
```

## Running Tests

```bash
# Run all tests
bats tests/

# Run specific test file
bats tests/setup-task-harness.bats
bats tests/validate-yaml.bats
bats tests/lib-modules.bats

# Run with verbose output
bats --verbose-run tests/

# Run with TAP output
bats --tap tests/
```

## Test Structure

```
tests/
├── README.md           # This file
├── test_helper.bash    # Common setup, fixtures, assertions
├── fixtures/           # Static test fixtures (optional)
├── setup-task-harness.bats  # Tests for setup script
├── validate-yaml.bats       # Tests for validation script
└── lib-modules.bats         # Tests for library modules
```

## Test Files

### `setup-task-harness.bats`

Tests for `scripts/setup-task-harness.sh`:
- Basic functionality (usage, file validation)
- Session creation and directory structure
- Multi-task handling
- Dependency validation (circular, invalid references)
- Dry-run mode
- Configuration parsing
- Session ID handling

### `validate-yaml.bats`

Tests for `scripts/validate-yaml.sh`:
- Basic validation functionality
- Schema validation (missing fields)
- Duplicate ID detection
- Dependency validation
- Quality gates summary
- Output format

### `lib-modules.bats`

Tests for library modules in `hooks/lib/`:
- `logging.sh` - Logging functions
- `state.sh` - State management functions
- `validation.sh` - Validation functions
- `git.sh` - Git operation functions
- `prompt.sh` - Prompt building functions
- Integration tests for all modules together

## Test Helper Functions

The `test_helper.bash` provides:

### Setup/Teardown
- `setup_test_tmp` - Create isolated temp directory
- `teardown_test_tmp` - Clean up temp directory

### Fixture Creators
- `create_minimal_yaml` - Single task YAML
- `create_multi_task_yaml` - Three tasks with dependencies
- `create_circular_yaml` - YAML with circular dependencies
- `create_invalid_dep_yaml` - YAML with invalid dependency reference
- `create_duplicate_id_yaml` - YAML with duplicate task IDs
- `create_quality_gates_yaml` - YAML with all quality gate types

### State Helpers
- `create_mock_state` - Create mock session state file

### Assertions
- `assert_file_exists` - Check file exists
- `assert_file_contains` - Check file contains pattern
- `assert_json_field` - Check JSON field value
- `assert_output_contains` - Check command output
- `assert_success` - Check exit code 0
- `assert_failure` - Check exit code != 0

## Writing New Tests

```bash
#!/usr/bin/env bats

load test_helper

setup() {
  setup_test_tmp
}

teardown() {
  teardown_test_tmp
}

@test "my test description" {
  create_minimal_yaml "tasks.yaml"
  cd "$TEST_TMP"

  run bash "${SCRIPTS_DIR}/my-script.sh" "tasks.yaml"
  assert_success
  assert_output_contains "expected output"
}
```

## CI Integration

Add to your CI pipeline:

```yaml
# GitHub Actions
- name: Install bats
  run: npm install -g bats

- name: Run task-harness tests
  run: bats ~/.claude/plugins/local-plugins/task-harness/tests/
```

## Coverage

Current test coverage:
- Setup script: ~90%
- Validate script: ~85%
- Library modules: ~80%

Tests focus on:
- Happy path functionality
- Error handling
- Edge cases (circular deps, missing files)
- Integration between components
