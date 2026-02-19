# Stage Details

Detailed breakdown of each stage with specific actions.

## Stage 1: Planning & Discovery

**Duration:** 15-30 minutes

**Actions:**
1. Activate Serena: `mcp__serena__activate_project("root")`
2. Get overview: `mcp__serena__get_project_overview()`
3. Run `/task-router [feature]` for plugin recommendations
4. Use Explore agent to map relevant codebase areas
5. Search for similar features: `mcp__serena__search_code("similar")`
6. Create TodoWrite items for all 12 stages
7. Document patterns that must be followed

**Exit Criteria:**
- [ ] Todos created for all stages
- [ ] Existing patterns documented
- [ ] Reusable code identified

---

## Stage 2: Architecture & Design

**Duration:** 30-60 minutes

**Actions:**
1. Use architecture-strategist agent for design review
2. Search patterns: `mcp__serena__search_code("architecture")`
3. Find base classes: `mcp__serena__get_type_hierarchy("Base")`
4. Use database-architect if DB changes needed
5. Design data models extending existing types
6. Define API contracts following existing patterns

**Exit Criteria:**
- [ ] Data models designed
- [ ] API contracts defined
- [ ] Base classes identified for extension

---

## Stage 3: Research & Context

**Duration:** 30-45 minutes

**Actions:**
1. Deep Explore agent analysis
2. Use pattern-recognition-specialist
3. Find reusable code: `mcp__serena__find_symbol("Service")`
4. Check references: `mcp__serena__find_references("Related")`
5. Document extend vs create decisions

**Exit Criteria:**
- [ ] All reusable code documented
- [ ] Extend vs create decided for each component

---

## Stage 4: Development Setup

**Duration:** 15-30 minutes

**Actions:**
1. Create branch: `git checkout -b feature/[name]`
2. Install dependencies
3. Configure environment variables
4. Find migration patterns: `mcp__serena__search_code("migration")`
5. Create migrations following patterns
6. Test migrations locally

**Exit Criteria:**
- [ ] Branch created
- [ ] Dependencies installed
- [ ] Migrations working locally

---

## Stage 5: Implementation

**Duration:** Variable (main development work)

**⚠️ BEFORE EVERY NEW FILE:**
```
mcp__serena__find_symbol("Name")
mcp__serena__search_code("description")
mcp__serena__get_type_hierarchy("Base")
```

**Actions:**
1. Use backend-architect for backend review
2. Use frontend-developer for UI implementation
3. Create code ONLY after Serena verification
4. Extend existing code where possible
5. Follow patterns exactly

**Exit Criteria:**
- [ ] No duplicate code (Serena verified)
- [ ] All code follows existing patterns
- [ ] Backend complete
- [ ] Frontend complete

---

## Stage 6: Testing

**Duration:** 1-2 hours

**Actions:**
1. Find test patterns: `mcp__serena__search_code("test")`
2. Use test-automator agent
3. Use security-sentinel for security audit
4. Use performance-engineer for performance review
5. Achieve >80% coverage
6. All tests passing

**Exit Criteria:**
- [ ] >80% unit test coverage
- [ ] Integration tests complete
- [ ] Security audit passed
- [ ] All tests green

---

## Stage 7: Code Review

**Duration:** 30-60 minutes

**Actions:**
1. Run linter: `npm run lint`
2. Use code-reviewer agent
3. Use code-simplicity-reviewer
4. Verify no duplicates: `mcp__serena__find_symbol("NewCode")`
5. Address all feedback

**Exit Criteria:**
- [ ] Linting passed
- [ ] Review feedback addressed
- [ ] No duplicates (Serena verified)

---

## Stage 8: Documentation

**Duration:** 30-45 minutes

**Actions:**
1. Use docs-architect agent
2. Add JSDoc/TSDoc comments
3. Update README with feature info
4. Update CLAUDE.md with new patterns

**Exit Criteria:**
- [ ] Code documented
- [ ] README updated
- [ ] CLAUDE.md updated

---

## Stage 9: Deployment Preparation

**Duration:** 30-60 minutes

**Actions:**
1. Use deployment-engineer agent
2. Update Docker configuration
3. Update CI/CD pipeline
4. Configure monitoring

**Exit Criteria:**
- [ ] Docker configured
- [ ] CI/CD updated
- [ ] Monitoring ready

---

## Stage 10: Pre-Deployment

**Duration:** 1-2 hours

**Actions:**
1. Use deployment-verification-agent
2. Deploy to staging
3. Run full test suite in staging
4. Test rollback procedure
5. Use data-migration-expert if migrations

**Exit Criteria:**
- [ ] Staging deployment successful
- [ ] All tests pass in staging
- [ ] Rollback verified

---

## Stage 11: Deployment

**Duration:** 30 minutes - 2 hours

**Actions:**
1. Execute production deployment
2. Run migrations
3. Verify health checks
4. Monitor error rates
5. Test critical paths
6. Notify team

**Exit Criteria:**
- [ ] Production deployed
- [ ] Health checks passing
- [ ] Error rates normal
- [ ] Team notified

---

## Stage 12: Post-Deployment

**Duration:** Ongoing (24h+ monitoring)

**Actions:**
1. Use observability-engineer for monitoring
2. Use performance-oracle for analysis
3. Monitor for 24 hours
4. Document retrospective
5. Update changelog
6. Add new patterns to CLAUDE.md

**Exit Criteria:**
- [ ] 24h monitoring complete
- [ ] Retrospective documented
- [ ] Changelog updated
