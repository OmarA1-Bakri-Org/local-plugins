---
description: View implementation checklist for a stage or all stages
argument-hint: [stage-number or 'all']
allowed-tools: ["Read", "TodoRead"]
---

# Feature Implementation Checklist

**Requested:** $ARGUMENTS

## All 12 Stages Overview

### Stage 1: Planning & Discovery
- Run /task-router for plugin recommendations
- Use Explore agent to map codebase
- Use Serena: get_project_overview, get_file_tree
- Create TodoWrite items for all stages
- Document existing patterns to follow

### Stage 2: Architecture & Design
- Use architecture-strategist agent
- Use database-architect agent (if DB needed)
- Serena: search_code for existing patterns
- Serena: get_type_hierarchy for base classes
- Design data models extending existing types

### Stage 3: Research & Context
- Use pattern-recognition-specialist agent
- Use framework-docs-researcher agent
- Serena: find_symbol for reusable code
- Serena: find_references to understand usage
- Document: extend vs create decisions

### Stage 4: Development Setup
- Create feature branch: git checkout -b feature/[name]
- Install dependencies
- Configure environment variables
- Create database migrations (following existing patterns)
- Test migrations locally

### Stage 5: Implementation (CRITICAL)
**BEFORE EVERY NEW FILE:**
- Serena: find_symbol("NameToCreate")
- Serena: search_code("description")
- Serena: get_type_hierarchy("BaseClass")
- If similar exists → EXTEND, don't create

**Then:**
- Use backend-architect agent
- Use frontend-developer agent
- Follow patterns found by Serena exactly

### Stage 6: Testing
- Use test-automator agent
- Use security-sentinel agent
- Serena: search_code for test patterns
- Unit tests: >80% coverage
- Integration tests complete
- All tests passing

### Stage 7: Code Review
- Use code-reviewer agent
- Use code-simplicity-reviewer agent
- Run linter: npm run lint
- Serena: verify no duplicates created
- Address all feedback

### Stage 8: Documentation
- Use docs-architect agent
- Add JSDoc/TSDoc comments
- Update README
- Update CLAUDE.md with new patterns

### Stage 9: Deployment Preparation
- Use deployment-engineer agent
- Configure Docker
- Configure CI/CD pipeline
- Set up monitoring

### Stage 10: Pre-Deployment
- Use deployment-verification-agent
- Deploy to staging
- Run full test suite in staging
- Test rollback procedure

### Stage 11: Deployment
- Execute production deployment
- Verify health checks
- Monitor error rates
- Test critical paths
- Notify team

### Stage 12: Post-Deployment
- Use observability-engineer agent
- Monitor for 24h
- Document retrospective
- Update changelog
- Add new patterns to CLAUDE.md

---

Use `/feature-todo:implement [name]` for the full automated workflow.
Use `/feature-todo:stage [number] [name]` to run a specific stage.
