---
description: Analyzes your task and recommends the best plugins, skills, and agents to use (349 plugins available)
argument-hint: [task-description]
allowed-tools: ["Read", "Glob", "Grep", "WebSearch", "AskUserQuestion"]
---

# Task Router - Smart Plugin & Skill Selector

Analyze your task and recommend the most appropriate plugins, skills, and agents from your installed collection of **349 plugins**.

## Arguments

- `$ARGUMENTS` - Your task description (optional - will prompt if not provided)

## Instructions

When invoked, follow these steps:

### Step 1: Gather Task Description

If `$ARGUMENTS` is empty, ask the user to describe their task:
```
What task would you like help with? Please describe:
- What you're trying to accomplish
- Any specific requirements or constraints
- Your tech stack (if relevant)
```

### Step 2: Classify the Task

Analyze the task against these categories (may match multiple):

| Category | Keywords |
|----------|----------|
| **sales** | lead, prospect, crm, hubspot, outreach, campaign, discovery, roi |
| **testing** | test, qa, coverage, mock, e2e, unit, integration, mutation, smoke |
| **api** | api, endpoint, rest, graphql, grpc, webhook, gateway, authentication |
| **devops** | deploy, docker, kubernetes, ci/cd, terraform, helm, infrastructure |
| **ml** | model, training, prediction, ml, ai, neural, nlp, llm, rag |
| **data** | database, postgres, sql, migration, query, etl, orm, nosql |
| **security** | security, audit, vulnerability, compliance, scan, owasp, gdpr |
| **frontend** | react, vue, component, ui, accessibility, responsive, design |
| **backend** | server, service, microservice, fastapi, django, express |
| **documentation** | docs, readme, guide, tutorial, openapi, changelog |
| **crypto** | blockchain, web3, defi, nft, crypto, wallet, token, trading |
| **observability** | monitoring, logging, tracing, metrics, alerting, dashboard |

### Step 3: Match to Available Plugins (349 Total)

Map the task to relevant plugins. Key categories:

**Sales & CRM (5 plugins):**
- discovery-questionnaire, sow-generator, roi-calculator
- customer-sales-automation (workflow)

**Testing & QA (32 plugins):**
- Unit: unit-test-generator, test-doubles-generator
- E2E: e2e-test-framework, playwright, visual-regression-tester
- Performance: performance-test-suite, load-test-runner, api-load-tester
- Security: security-test-scanner, penetration-tester
- Workflows: api-test-automation, tdd-workflows, unit-testing

**API Development (42 plugins):**
- Generators: rest-api-generator, graphql-server-builder, grpc-service-generator
- Auth: api-authentication-builder, authentication-validator
- Tools: api-rate-limiter, api-cache-manager, api-gateway-builder
- Docs: api-documentation-generator, api-contract-generator
- Security: api-security-scanner, api-fuzzer
- Workflows: api-scaffolding, backend-api-security

**DevOps & Infrastructure (48 plugins):**
- Containers: docker-compose-generator, container-security-scanner
- K8s: kubernetes-deployment-creator, helm-chart-generator
- CI/CD: ci-cd-pipeline-builder, gitops-workflow-builder
- IaC: terraform-module-builder, ansible-playbook-creator
- Monitoring: monitoring-stack-deployer, distributed-tracing-setup
- Workflows: cicd-automation, kubernetes-operations, cloud-infrastructure

**AI/ML (35 plugins):**
- Training: ml-model-trainer, hyperparameter-tuner, deep-learning-optimizer
- NLP: nlp-text-analyzer, sentiment-analysis-tool
- Deploy: model-deployment-helper, model-versioning-tracker
- Workflows: machine-learning-ops, llm-application-dev

**Data & Databases (38 plugins):**
- Management: database-migration-manager, database-schema-designer
- Performance: sql-query-optimizer, database-index-advisor
- Security: database-security-scanner, database-audit-logger
- Workflows: database-design, database-migrations, data-engineering

**Security (32 plugins):**
- Scanning: vulnerability-scanner, secret-scanner, penetration-tester
- Web: sql-injection-detector, xss-vulnerability-scanner
- Compliance: gdpr-compliance-scanner, owasp-compliance-checker, soc2-audit-helper
- Workflows: security-scanning, security-compliance

**Crypto & Web3 (22 plugins):**
- Analysis: on-chain-analytics, mempool-analyzer, whale-alert-monitor
- DeFi: defi-yield-optimizer, flash-loan-simulator, liquidity-pool-analyzer
- Workflows: blockchain-web3, quantitative-trading

**Observability (20 plugins):**
- Monitoring: apm-dashboard-creator, metrics-aggregator, alerting-rule-creator
- Debugging: memory-leak-detector, bottleneck-detector
- Workflows: observability-monitoring, debugging-toolkit

**Code Quality (12 plugins):**
- code-review, code-review-ai, comprehensive-review
- codebase-cleanup, code-refactoring
- compound-engineering (advanced reviews)

**Workflows & Automation (12 plugins):**
- workflow-orchestrator, n8n-workflow-designer, zapier-zap-builder
- overnight-dev, sugar, vibe-guide

### Step 4: Build Execution Plan

Create a recommended workflow:
1. **Phase 1 - Setup**: Preparation and configuration
2. **Phase 2 - Core**: Main implementation
3. **Phase 3 - Quality**: Testing and validation (often parallel)
4. **Phase 4 - Deploy**: Deployment and monitoring

### Step 5: Present Recommendations

Output in this format:

```
## Task Analysis

**Categories**: [list identified categories]
**Complexity**: Simple | Medium | High | Complex
**Estimated Time**: X-Y minutes
**Plugins Available**: 349

## Recommended Plugins

### Primary (Must Use)
1. `plugin-name` - Why it's essential

### Supporting (Should Use)
1. `plugin-name` - How it helps

### Optional (Nice to Have)
1. `plugin-name` - Additional benefit

### Workflows to Consider
1. `workflow-name` - Comprehensive workflow for this domain

## Execution Plan

### Phase 1: [Setup]
- `/plugin:skill` - Description

### Phase 2: [Core]
- `/plugin:skill` - Description

### Phase 3: [Quality]
- `/plugin:skill` - Description (can run in parallel)

### Phase 4: [Deploy]
- `/plugin:skill` - Description

## Risks & Considerations
- Potential issue and mitigation

## Ready to Execute?
Reply with "yes" to start, or ask questions about the plan.
```

## Examples

### Example 1: API Development
```
User: /task-router Build a REST API with JWT auth, rate limiting, and deploy to Kubernetes

Analysis:
- Categories: api, devops, security
- Complexity: High
- Time: 60-90 minutes

Primary Plugins:
1. rest-api-generator - Generate API structure
2. api-authentication-builder - JWT authentication
3. kubernetes-deployment-creator - K8s deployment

Supporting:
4. api-rate-limiter - Rate limiting
5. api-security-scanner - Security validation
6. helm-chart-generator - K8s packaging

Workflows:
- cicd-automation, backend-development

Execution:
Phase 1: Generate API + auth
Phase 2: Add rate limiting
Phase 3: Security scan + docs (parallel)
Phase 4: K8s deploy
```

### Example 2: ML Pipeline
```
User: /task-router Train a sentiment classifier and deploy as API

Analysis:
- Categories: ml, api
- Complexity: Very High
- Time: 2-3 hours

Primary Plugins:
1. sentiment-analysis-tool - Sentiment model
2. ml-model-trainer - Training pipeline
3. model-deployment-helper - Model serving

Supporting:
4. feature-engineering-toolkit - Feature prep
5. experiment-tracking-setup - Track experiments
6. rest-api-generator - API wrapper

Workflows:
- machine-learning-ops, llm-application-dev

Execution:
Phase 1: Data prep + features
Phase 2: Train model
Phase 3: Evaluate + API wrap
Phase 4: Deploy
```

### Example 3: Security Audit
```
User: /task-router Run a complete security audit on my application

Analysis:
- Categories: security
- Complexity: Medium
- Time: 45-60 minutes

Primary Plugins:
1. security-scanning (workflow) - Comprehensive scanning
2. vulnerability-scanner - Vulnerability detection
3. secret-scanner - Secret detection

Supporting:
4. sql-injection-detector - SQLi checks
5. xss-vulnerability-scanner - XSS checks
6. owasp-compliance-checker - OWASP compliance

Optional:
7. penetration-tester - Pen testing
8. security-audit-reporter - Report generation

Execution:
Phase 1: Run all scanners (parallel)
Phase 2: Analyze findings
Phase 3: Generate compliance report
```
