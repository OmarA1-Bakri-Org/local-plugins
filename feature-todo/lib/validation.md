# Input Validation Utilities

This file provides validation patterns for the feature-todo plugin.

## Feature Name Validation

**Valid feature names must:**
- Be 1-100 characters long
- Contain only alphanumeric characters, hyphens, and underscores
- Start with a letter or number
- Not contain shell metacharacters

**Validation Pattern:**
```regex
^[a-zA-Z0-9][a-zA-Z0-9_-]{0,99}$
```

**Dangerous Characters to Reject:**
```
; | & $ ` " ' \ ( ) { } [ ] < > ! # * ? ~
```

## Stage Number Validation

**Valid stage numbers:**
- Must be an integer
- Range: 1-12 (inclusive)
- No leading zeros (except "0" itself, which is invalid)

**Validation Pattern:**
```regex
^([1-9]|1[0-2])$
```

## Validation Instructions for Commands

### For implement.md

Before using `$ARGUMENTS`, validate:

```
## INPUT VALIDATION (REQUIRED FIRST STEP)

Validate the feature name from $ARGUMENTS:

1. **Check if empty**: If $ARGUMENTS is empty or whitespace-only:
   - STOP and output: "Error: Feature name is required. Usage: /feature-todo:implement [feature-name]"

2. **Check for dangerous characters**: If $ARGUMENTS contains any of: ; | & $ ` " ' \ ( ) { } [ ] < > ! # * ? ~
   - STOP and output: "Error: Feature name contains invalid characters. Use only letters, numbers, hyphens, and underscores."

3. **Check length**: If $ARGUMENTS is longer than 100 characters:
   - STOP and output: "Error: Feature name too long. Maximum 100 characters."

4. **Check format**: If $ARGUMENTS doesn't match pattern ^[a-zA-Z0-9][a-zA-Z0-9_-]*$:
   - STOP and output: "Error: Feature name must start with a letter or number and contain only letters, numbers, hyphens, and underscores."

Only proceed if ALL validations pass.
```

### For stage.md

Before using stage number from $ARGUMENTS, validate:

```
## INPUT VALIDATION (REQUIRED FIRST STEP)

Parse and validate arguments: $ARGUMENTS should be "[stage-number] [feature-name]"

1. **Split arguments**: Extract first token as stage_number, rest as feature_name

2. **Validate stage number**:
   - Must be a number between 1 and 12
   - If not a number: STOP and output: "Error: Stage must be a number 1-12. Usage: /feature-todo:stage [1-12] [feature-name]"
   - If out of range: STOP and output: "Error: Stage must be between 1 and 12. Got: [stage_number]"

3. **Validate feature name**: Apply same validation as implement.md

Only proceed if ALL validations pass.
```

## Sanitization Function

When feature name passes validation, sanitize for use in prompts:

```
SANITIZED_FEATURE = Replace any remaining special chars with underscore
SANITIZED_FEATURE = Trim to 100 chars max
SANITIZED_FEATURE = Lowercase for consistency
```

## Error Response Format

All validation errors should follow this format:

```
## Validation Error

**Error Code**: [INVALID_INPUT | MISSING_REQUIRED | OUT_OF_RANGE | INVALID_FORMAT]
**Field**: [field_name]
**Message**: [human-readable message]
**Usage**: [correct usage example]
```
