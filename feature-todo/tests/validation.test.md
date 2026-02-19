# Validation Unit Tests

Test cases for input validation across all commands.

## Test Suite: Feature Name Validation

### Test Case 1: Empty Input
```
Input: ""
Expected: MISSING_REQUIRED error
Command: /feature-todo:implement
```

### Test Case 2: Whitespace Only
```
Input: "   "
Expected: MISSING_REQUIRED error
Command: /feature-todo:implement
```

### Test Case 3: Valid Simple Name
```
Input: "user-auth"
Expected: Pass validation, FEATURE_NAME = "user-auth"
Command: /feature-todo:implement user-auth
```

### Test Case 4: Valid with Numbers
```
Input: "feature123"
Expected: Pass validation, FEATURE_NAME = "feature123"
Command: /feature-todo:implement feature123
```

### Test Case 5: Valid with Underscores
```
Input: "my_feature_name"
Expected: Pass validation
Command: /feature-todo:implement my_feature_name
```

### Test Case 6: Dangerous Character - Semicolon
```
Input: "feature;rm -rf"
Expected: INVALID_INPUT error - dangerous characters
Command: /feature-todo:implement "feature;rm -rf"
```

### Test Case 7: Dangerous Character - Pipe
```
Input: "feature|cat /etc/passwd"
Expected: INVALID_INPUT error - dangerous characters
Command: /feature-todo:implement "feature|cat /etc/passwd"
```

### Test Case 8: Dangerous Character - Backtick
```
Input: "feature`whoami`"
Expected: INVALID_INPUT error - dangerous characters
Command: /feature-todo:implement "feature`whoami`"
```

### Test Case 9: Dangerous Character - Dollar Sign
```
Input: "feature$HOME"
Expected: INVALID_INPUT error - dangerous characters
Command: /feature-todo:implement "feature$HOME"
```

### Test Case 10: All Dangerous Characters
Test each of: `; | & $ \` " ' \ ( ) { } [ ] < > ! # * ? ~`
```
Expected: INVALID_INPUT error for each
```

### Test Case 11: Too Long (101+ chars)
```
Input: "a" * 101
Expected: INVALID_INPUT error - too long
```

### Test Case 12: Exactly 100 Characters
```
Input: "a" * 100
Expected: Pass validation (boundary case)
```

### Test Case 13: Starts with Hyphen
```
Input: "-feature"
Expected: INVALID_FORMAT error - must start with letter/number
```

### Test Case 14: Starts with Underscore
```
Input: "_feature"
Expected: INVALID_FORMAT error - must start with letter/number
```

### Test Case 15: Starts with Number
```
Input: "123feature"
Expected: Pass validation (numbers are valid starters)
```

### Test Case 16: Mixed Case
```
Input: "MyFeatureName"
Expected: Pass, stored as "myfeaturename" (lowercase)
```

### Test Case 17: Unicode Characters
```
Input: "feature-ñame"
Expected: INVALID_INPUT error (ASCII only)
```

### Test Case 18: Spaces in Name
```
Input: "my feature name"
Expected: INVALID_INPUT error (spaces not allowed)
```

## Test Suite: Stage Number Validation

### Test Case 19: Valid Stage 1
```
Input: "1 feature-name"
Expected: STAGE_NUMBER = 1, FEATURE_NAME = "feature-name"
Command: /feature-todo:stage 1 feature-name
```

### Test Case 20: Valid Stage 12
```
Input: "12 feature-name"
Expected: STAGE_NUMBER = 12, FEATURE_NAME = "feature-name"
Command: /feature-todo:stage 12 feature-name
```

### Test Case 21: Stage 0 (Invalid)
```
Input: "0 feature-name"
Expected: OUT_OF_RANGE error
```

### Test Case 22: Stage 13 (Invalid)
```
Input: "13 feature-name"
Expected: OUT_OF_RANGE error
```

### Test Case 23: Negative Stage
```
Input: "-1 feature-name"
Expected: OUT_OF_RANGE error or INVALID_FORMAT
```

### Test Case 24: Non-Numeric Stage
```
Input: "abc feature-name"
Expected: INVALID_FORMAT error - not a number
```

### Test Case 25: Decimal Stage
```
Input: "1.5 feature-name"
Expected: INVALID_FORMAT error - must be integer
```

### Test Case 26: Missing Feature Name After Stage
```
Input: "5"
Expected: MISSING_REQUIRED error - feature name required
```

### Test Case 27: Stage with Leading Zeros
```
Input: "01 feature-name"
Expected: STAGE_NUMBER = 1 (parsed as integer)
```

### Test Case 28: Empty Arguments
```
Input: ""
Expected: MISSING_REQUIRED error - both stage and feature required
```

## Test Execution

### Manual Test Procedure
```
1. Install plugin: /plugin install ./feature-todo
2. Run each test case command
3. Verify expected error or success
4. Document any failures
```

### Automated Test Script
```bash
#!/bin/bash
# tests/run-validation-tests.sh

echo "Running validation test suite..."

# Test cases stored in array
# Each test outputs PASS or FAIL
```

## Expected Results Summary

| Category | Tests | Expected Pass | Security Critical |
|----------|-------|---------------|-------------------|
| Empty/Null | 2 | 2 | No |
| Valid Names | 5 | 5 | No |
| Dangerous Chars | 5+ | 5+ | YES |
| Length | 2 | 2 | No |
| Format | 4 | 4 | No |
| Stage Range | 5 | 5 | No |
| Stage Format | 4 | 4 | No |

## Regression Markers

If any test fails after code changes, immediately investigate:
- Security-critical tests (dangerous chars) - BLOCK deployment
- Format tests - Review validation regex
- Boundary tests - Check off-by-one errors
