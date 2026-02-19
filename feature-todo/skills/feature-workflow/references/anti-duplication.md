# Anti-Duplication Protocol

## The Golden Rule

**SEARCH BEFORE CREATE** - Never create new code without Serena verification.

## Required Serena Checks

Before creating ANY new file:

```
# 1. Check if name exists
mcp__serena__find_symbol("NameYouWantToCreate")

# 2. Search for similar functionality  
mcp__serena__search_code("description of what you're building")

# 3. Find base classes to extend
mcp__serena__get_type_hierarchy("PotentialBaseClass")

# 4. Check usage patterns
mcp__serena__find_references("SimilarExistingSymbol")
```

## Decision Matrix

| Serena Result | Action |
|---------------|--------|
| Exact match found | Use existing, don't create |
| Similar found | Extend existing |
| Base class found | Inherit from it |
| Nothing found | Create new (following patterns) |

## By File Type

| Creating | Serena Search | If Found |
|----------|---------------|----------|
| Utility | `find_symbol("util")` | Add to existing file |
| Service | `find_symbol("Service")` + `get_type_hierarchy` | Extend base |
| Component | `search_code("component description")` | Reuse/extend |
| Hook | `find_symbol("use")` | Compose existing |
| Type | `find_symbol("interface")` | Extend interface |
| Test | `search_code("test helper")` | Reuse utilities |

## Pattern Compliance

Before writing code, verify patterns with Serena:

```
# Find naming conventions
mcp__serena__find_symbol("Service")  # See how services are named

# Find folder structure
mcp__serena__get_file_tree()

# Find import patterns
mcp__serena__search_code("import from")
```

## Violations

These block completion:
- Creating file without Serena search
- Duplicating existing functionality
- Ignoring base classes from `get_type_hierarchy`
- Not following naming conventions

## Fallback (if Serena unavailable)

Use Grep/Glob:
```bash
grep -r "NameToCreate" --include="*.ts"
find . -name "*.service.ts"
```

But Serena is preferred for semantic understanding.
