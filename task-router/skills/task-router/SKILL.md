---
name: task-router
description: |
  Analyzes your task and recommends the best plugins, skills, and agents to use.
  Use when starting a complex task that could benefit from multiple tools, when unsure which plugin to use, or when you want an optimal workflow recommendation.
  Trigger with "task router", "which plugins for", "recommend tools for", or "analyze this task".
allowed-tools: Read, Glob, Grep, WebSearch, AskUserQuestion
version: 3.0.0
author: Claude Code Community <community@claude-code.dev>
license: MIT
---

# Task Router - Intelligent Plugin Recommender

Analyzes user tasks and recommends the optimal combination of plugins, skills, and agents for efficient execution.

## Overview

Task Router is an intelligent skill that:

1. **Analyzes** your task description to understand intent and requirements
2. **Classifies** the task across 12+ domains (API, DevOps, ML, Testing, Security, etc.)
3. **Recommends** the best plugins from **349 installed plugins**
4. **Plans** step-by-step execution workflows with phases
5. **Estimates** time and complexity for planning

It serves as a smart orchestrator, helping you navigate the vast plugin ecosystem efficiently.

## Prerequisites

- **Installed plugins** - 349 plugins currently available
- **Clear task description** - Specific requirements lead to better matches

## Instructions

### Step 1: Receive Task Description

Accept the user's task description. If unclear, ask clarifying questions:
- What is the end goal?
- What technology stack is involved?
- Any constraints (time, security, compliance)?

### Step 2: Classify the Task

Map the task to relevant categories using keyword analysis:

```javascript
const CATEGORY_KEYWORDS = {
  sales: ['sales', 'prospect', 'lead', 'crm', 'hubspot', 'outreach', 'campaign', 'discovery', 'sow', 'roi', 'customer', 'pipeline'],
  testing: ['test', 'qa', 'coverage', 'mock', 'e2e', 'unit', 'integration', 'mutation', 'smoke', 'regression', 'snapshot', 'playwright'],
  api: ['api', 'endpoint', 'rest', 'graphql', 'grpc', 'webhook', 'gateway', 'authentication', 'rate-limit', 'swagger', 'openapi'],
  devops: ['deploy', 'docker', 'kubernetes', 'k8s', 'ci', 'cd', 'pipeline', 'terraform', 'helm', 'infrastructure', 'gitops', 'ansible'],
  ml: ['model', 'training', 'prediction', 'ml', 'ai', 'neural', 'nlp', 'vision', 'sentiment', 'classification', 'clustering', 'llm', 'rag'],
  data: ['database', 'postgres', 'sql', 'migration', 'query', 'etl', 'orm', 'nosql', 'redis', 'mongo', 'schema', 'backup'],
  security: ['security', 'audit', 'vulnerability', 'compliance', 'scan', 'owasp', 'gdpr', 'encryption', 'secret', 'penetration', 'soc2', 'hipaa'],
  frontend: ['react', 'vue', 'angular', 'component', 'ui', 'accessibility', 'responsive', 'design', 'css', 'browser', 'mobile'],
  backend: ['server', 'service', 'microservice', 'worker', 'queue', 'cache', 'session', 'fastapi', 'django', 'express'],
  documentation: ['docs', 'readme', 'guide', 'tutorial', 'openapi', 'changelog', 'comment'],
  crypto: ['blockchain', 'web3', 'defi', 'nft', 'crypto', 'wallet', 'token', 'trading', 'mempool'],
  observability: ['monitoring', 'logging', 'tracing', 'metrics', 'alerting', 'dashboard', 'apm', 'sentry']
};
```

### Step 3: Match to Plugin Categories

#### Sales & CRM
- discovery-questionnaire, sow-generator, roi-calculator
- customer-sales-automation (workflow)

#### Testing & QA (30+ plugins)
- **Unit/Integration**: unit-test-generator, integration-test-runner, test-doubles-generator
- **E2E**: e2e-test-framework, playwright, visual-regression-tester
- **Performance**: performance-test-suite, load-test-runner, api-load-tester
- **Mutation**: mutation-test-runner
- **Other**: smoke-test-runner, regression-test-tracker, snapshot-test-manager, test-orchestrator, test-coverage-analyzer, test-data-generator, test-environment-manager, test-report-generator, contract-test-validator, mobile-app-tester, browser-compatibility-tester
- **Workflows**: api-test-automation, tdd-workflows, unit-testing, performance-testing-review

#### API Development (40+ plugins)
- **Generators**: rest-api-generator, graphql-server-builder, grpc-service-generator, websocket-server-builder
- **Auth**: api-authentication-builder, authentication-validator
- **Documentation**: api-documentation-generator, api-contract-generator, api-schema-validator
- **Security**: api-security-scanner, api-fuzzer, cors-policy-validator, csrf-protection-validator, input-validation-scanner
- **Performance**: api-rate-limiter, api-cache-manager, api-throttling-manager, api-batch-processor
- **Tools**: api-gateway-builder, api-mock-server, api-sdk-generator, api-versioning-manager, api-migration-tool, api-error-handler, api-event-emitter, api-request-logger, api-response-validator, api-monitoring-dashboard, webhook-handler-creator
- **Workflows**: api-scaffolding, api-testing-observability, backend-api-security

#### DevOps & Infrastructure (35+ plugins)
- **Containers**: docker-compose-generator, container-registry-manager, container-security-scanner
- **Kubernetes**: kubernetes-deployment-creator, helm-chart-generator, kubernetes-operations (workflow)
- **CI/CD**: ci-cd-pipeline-builder, gitops-workflow-builder, deployment-pipeline-orchestrator, deployment-rollback-manager
- **IaC**: terraform-module-builder, infrastructure-as-code-generator, ansible-playbook-creator
- **Cloud**: cloud-cost-optimizer, auto-scaling-configurator, load-balancer-configurator
- **Monitoring**: monitoring-stack-deployer, distributed-tracing-setup, log-aggregation-setup, synthetic-monitoring-setup
- **Other**: disaster-recovery-planner, backup-strategy-implementor, infrastructure-drift-detector, environment-config-manager, service-mesh-configurator
- **Workflows**: cicd-automation, cloud-infrastructure, deployment-strategies, deployment-validation, devops-automation-pack

#### AI/ML (25+ plugins)
- **Training**: ml-model-trainer, hyperparameter-tuner, deep-learning-optimizer, transfer-learning-adapter
- **NLP**: nlp-text-analyzer, sentiment-analysis-tool, market-sentiment-analyzer
- **Vision**: computer-vision-processor
- **Data**: feature-engineering-toolkit, data-preprocessing-pipeline, dataset-splitter
- **Deployment**: model-deployment-helper, model-versioning-tracker
- **Evaluation**: model-evaluation-suite, model-explainability-tool
- **AutoML**: automl-pipeline-builder, classification-model-builder, clustering-algorithm-runner, recommendation-engine, neural-network-builder
- **LLM**: ollama-local-ai, ai-sdk-agents, domain-memory-agent
- **Workflows**: machine-learning-ops, llm-application-dev, ai-ml-engineering-pack

#### Data & Databases (30+ plugins)
- **Management**: database-migration-manager, database-schema-designer, database-diff-tool
- **Performance**: sql-query-optimizer, query-performance-analyzer, database-index-advisor, database-connection-pooler
- **Security**: database-security-scanner, database-audit-logger
- **Operations**: database-backup-automator, database-recovery-manager, database-replication-manager, database-archival-system
- **Advanced**: database-sharding-manager, database-partition-manager, database-deadlock-detector, database-cache-layer
- **Tools**: orm-code-generator, nosql-data-modeler, stored-procedure-generator, data-seeder-generator, data-visualization-creator, data-validation-engine
- **Monitoring**: database-health-monitor, database-transaction-monitor, database-documentation-gen
- **Workflows**: database-design, database-migrations, database-cloud-optimization, data-engineering, data-validation-suite

#### Security (25+ plugins)
- **Scanning**: security-scanning (workflow), vulnerability-scanner, secret-scanner, penetration-tester
- **Web**: sql-injection-detector, xss-vulnerability-scanner, security-headers-analyzer, security-misconfiguration-finder
- **Compliance**: gdpr-compliance-scanner, owasp-compliance-checker, hipaa-compliance-checker, pci-dss-validator, soc2-audit-helper, compliance-checker, compliance-report-generator
- **Tools**: encryption-tool, secrets-manager-integrator, ssl-certificate-manager, access-control-auditor
- **Response**: security-incident-responder, security-audit-reporter
- **Workflows**: security-compliance, backend-api-security, frontend-mobile-security, security-pro-pack, security-agent

#### Frontend & Mobile (20+ plugins)
- **Design**: design-to-code, frontend-design (official)
- **Testing**: accessibility-test-scanner, visual-regression-tester, browser-compatibility-tester
- **Workflows**: frontend-mobile-development, accessibility-compliance, multi-platform-apps, game-development

#### Backend Development (25+ plugins)
- **Languages**: python-development, javascript-typescript, jvm-languages, julia-development, functional-programming, systems-programming, shell-scripting
- **Frameworks**: fullstack-starter-pack
- **Workflows**: backend-development, full-stack-orchestration

#### Documentation (15+ plugins)
- documentation-generation (workflow), code-documentation (workflow)
- api-documentation-generator, database-documentation-gen
- tutorial-engineer (via compound-engineering)

#### Crypto & Web3 (20+ plugins)
- **Analysis**: on-chain-analytics, mempool-analyzer, whale-alert-monitor, liquidity-pool-analyzer
- **Trading**: trading-strategy-backtester, arbitrage-opportunity-finder, market-price-tracker, market-movers-scanner, crypto-signal-generator
- **DeFi**: defi-yield-optimizer, flash-loan-simulator, staking-rewards-optimizer, gas-fee-optimizer, dex-aggregator-router
- **Portfolio**: crypto-portfolio-tracker, crypto-tax-calculator, wallet-portfolio-tracker
- **NFT**: nft-rarity-analyzer, token-launch-tracker
- **Other**: blockchain-explorer-cli, cross-chain-bridge-monitor, crypto-news-aggregator, crypto-derivatives-tracker
- **Workflows**: blockchain-web3, quantitative-trading

#### Observability & Monitoring (15+ plugins)
- **APM**: apm-dashboard-creator, application-profiler, real-user-monitoring
- **Metrics**: metrics-aggregator, error-rate-monitor, response-time-tracker, throughput-analyzer, cpu-usage-monitor, resource-usage-tracker, sla-sli-tracker
- **Debugging**: memory-leak-detector, bottleneck-detector, network-latency-analyzer
- **Tools**: alerting-rule-creator, log-analysis-tool, anomaly-detection-system
- **Workflows**: observability-monitoring, distributed-debugging, error-debugging, error-diagnostics, debugging-toolkit

#### Code Quality & Review
- code-review (official), code-review-ai (workflow)
- codebase-cleanup, code-refactoring
- comprehensive-review, git-pr-workflows
- formatter, dependency-checker
- compound-engineering (includes specialized reviewers)

#### Workflow & Automation
- workflow-orchestrator, n8n-workflow-designer, zapier-zap-builder, make-scenario-builder
- calendar-to-workflow, overnight-dev
- sugar, vibe-guide

#### Special Tools
- **Git**: git-commit-smart, ai-commit-gen, commit-commands (official), github (official)
- **Context**: context7 (official), context-management (workflow), agent-context-manager, claude-never-forgets
- **LSPs**: pyright, rust-analyzer, typescript-lsp, clangd, jdtls, vscode-langservers, vtsls, powershell-editor-services
- **GCP/Vertex**: jeremy-vertex-*, jeremy-gcp-*, jeremy-genkit-*, jeremy-firestore, jeremy-adk-*
- **Plugin Dev**: plugin-dev (official), jeremy-plugin-tool, pi-pathfinder
- **Local**: task-harness, task-router, feature-todo

### Step 4: Build Execution Plan

Structure the workflow into phases:
- **Phase 1 - Setup**: Configuration and scaffolding
- **Phase 2 - Core**: Main implementation work
- **Phase 3 - Quality**: Testing and validation (often parallel)
- **Phase 4 - Deploy**: Deployment and monitoring

### Step 5: Output Recommendations

Present findings in structured format with:
- Task classification and complexity
- Primary, supporting, and optional plugins
- Phased execution plan
- Estimated time
- Risks and considerations

## Output

### Successful Analysis
```
## Task Analysis

**Categories**: api, security, devops
**Complexity**: High
**Estimated Time**: 60-90 minutes
**Plugins Available**: 349

## Recommended Plugins

### Primary (Must Use)
1. `rest-api-generator` - Generate API structure
2. `api-authentication-builder` - Add JWT authentication
3. `kubernetes-deployment-creator` - Deploy to K8s

### Supporting (Should Use)
1. `api-security-scanner` - Security audit
2. `api-documentation-generator` - OpenAPI docs
3. `helm-chart-generator` - K8s package management

### Optional (Nice to Have)
1. `monitoring-stack-deployer` - Add observability
2. `security-scanning` (workflow) - Comprehensive security

### Workflows to Consider
1. `cicd-automation` - Full CI/CD pipeline setup
2. `backend-development` - Backend architecture patterns

## Execution Plan

### Phase 1: Setup
- `/rest-api-generator:generate-rest-api`

### Phase 2: Core Implementation
- `/api-authentication-builder:build-auth-system`
- `/api-rate-limiter` (if needed)

### Phase 3: Quality (Parallel)
- `/api-security-scanner:scan-api-security`
- `/api-documentation-generator:generate-api-docs`
- `/unit-test-generator:generate-tests`

### Phase 4: Deploy
- `/kubernetes-deployment-creator:k8s-deploy`
- `/helm-chart-generator` (optional)
- `/monitoring-stack-deployer` (optional)

## Ready to Execute?
Reply "yes" to start the workflow.
```

## Error Handling

| Error | Cause | Resolution |
|-------|-------|------------|
| No matching plugins | Task too vague | Ask for more specific requirements |
| Multiple high matches | Ambiguous task | Present options and ask user to choose |
| Unknown domain | New task type | Fall back to general recommendations |

## Examples

### Example 1: Simple Sales Task

```
User: "Find fintech prospects and add them to HubSpot"

Analysis:
- Categories: sales
- Complexity: Simple
- Time: 15-20 minutes

Recommended:
1. discovery-questionnaire (gather ICP)
2. customer-sales-automation (workflow)

Workflow: Sequential - gather requirements, then implement
```

### Example 2: Complex API Task

```
User: "Build REST API with auth, rate limiting, deploy to K8s with monitoring"

Analysis:
- Categories: api, devops, security, observability
- Complexity: High
- Time: 90-120 minutes

Recommended:
Primary: rest-api-generator, api-authentication-builder, kubernetes-deployment-creator
Supporting: api-security-scanner, api-rate-limiter, monitoring-stack-deployer
Optional: helm-chart-generator, api-documentation-generator
Workflows: cicd-automation, backend-development

Workflow: Phased
- Phase 1: API generation + auth
- Phase 2: Security scan + rate limiting (parallel)
- Phase 3: K8s deployment + monitoring
```

### Example 3: ML Pipeline

```
User: "Train sentiment model and deploy as API"

Analysis:
- Categories: ml, api
- Complexity: Very High
- Time: 2-3 hours

Recommended:
Primary: sentiment-analysis-tool, ml-model-trainer, model-deployment-helper
Supporting: feature-engineering-toolkit, experiment-tracking-setup
Optional: api-documentation-generator
Workflows: machine-learning-ops, llm-application-dev

Workflow: Sequential with checkpoints
- Phase 1: Data prep + feature engineering
- Phase 2: Model training (checkpoint)
- Phase 3: Evaluation
- Phase 4: API deployment
```

### Example 4: Security Audit

```
User: "Run a complete security audit on my API"

Analysis:
- Categories: security, api
- Complexity: Medium
- Time: 45-60 minutes

Recommended:
Primary: security-scanning (workflow), api-security-scanner, vulnerability-scanner
Supporting: secret-scanner, sql-injection-detector, xss-vulnerability-scanner
Optional: penetration-tester, security-headers-analyzer
Compliance: owasp-compliance-checker, gdpr-compliance-scanner

Workflow: Parallel scanning
- Phase 1: All scanners run in parallel
- Phase 2: Consolidate findings
- Phase 3: Generate compliance report
```

### Example 5: Full-Stack Feature

```
User: "Add user authentication with OAuth, tests, and deploy"

Analysis:
- Categories: api, testing, devops, security
- Complexity: High
- Time: 2-3 hours

Recommended:
Primary: api-authentication-builder, unit-test-generator, ci-cd-pipeline-builder
Supporting: api-security-scanner, e2e-test-framework
Workflows: full-stack-orchestration, tdd-workflows, deployment-validation

Workflow: TDD approach
- Phase 1: Write tests first (tdd-workflows)
- Phase 2: Implement auth
- Phase 3: Security scan
- Phase 4: Deploy with CI/CD
```

### Example 6: Continuous Development Cycle (Feature Validation → Production)

```
User: "Set up a continuous development cycle from feature validation to production delivery"

Analysis:
- Categories: testing, devops, security, observability
- Complexity: Very High
- Time: 4-8 hours (initial setup), ongoing automation

## Phase A: Feature & Page Validation

Primary Plugins:
1. `visual-regression-tester` - Screenshot comparison for all pages
2. `playwright` - Browser automation for feature testing
3. `e2e-test-framework` - End-to-end user flow validation
4. `accessibility-test-scanner` - WCAG compliance checking
5. `api-test-automation` - API contract validation

Supporting:
6. `contract-test-validator` - API contract enforcement
7. `browser-compatibility-tester` - Cross-browser validation
8. `performance-test-suite` - Page load benchmarks

## Phase B: Quality Assurance

Primary Plugins:
1. `test-coverage-analyzer` - Coverage gap identification
2. `security-test-scanner` - Security vulnerability testing
3. `owasp-compliance-checker` - OWASP Top 10 compliance
4. `code-review` - Automated code review

Supporting:
5. `unit-test-generator` - Generate missing unit tests
6. `mutation-test-runner` - Test effectiveness validation
7. `vulnerability-scanner` - Dependency vulnerability scan
8. `smoke-test-runner` - Quick validation tests

## Phase C: Pre-Production Readiness

Primary Plugins:
1. `database-migration-manager` - Safe migration validation
2. `container-security-scanner` - Container vulnerability scan
3. `load-test-runner` - Load/stress testing
4. `deployment-validation` - Pre-deploy validation workflow

Supporting:
5. `database-security-scanner` - DB security checks
6. `api-load-tester` - API performance under load
7. `chaos-engineering-toolkit` - Resilience testing
8. `infrastructure-drift-detector` - Config drift detection

## Phase D: Production Delivery

Primary Plugins:
1. `deployment-pipeline-orchestrator` - Orchestrate deployment
2. `monitoring-stack-deployer` - Production monitoring
3. `alerting-rule-creator` - Alert configuration
4. `cicd-automation` - Full CI/CD workflow

Supporting:
5. `deployment-rollback-manager` - Rollback capabilities
6. `sla-sli-tracker` - SLA/SLI monitoring
7. `error-rate-monitor` - Error tracking
8. `distributed-tracing-setup` - Request tracing

## Recommended Workflows:
- `tdd-workflows` - Test-driven development
- `full-stack-orchestration` - Full-stack coordination
- `observability-monitoring` - Monitoring setup
- `security-compliance` - Security compliance
- `deployment-strategies` - Deploy strategy selection

## Execution Flow:
Phase A (Validation) → Phase B (QA) → Phase C (Pre-Prod) → Phase D (Deploy) → ✅ Production

Total Plugins: 42 across 4 phases
```

## Resources

- {baseDir}/docs/TASK_ROUTER_GUIDE.md - Complete guide
- {baseDir}/skills/task-router/QUICK_REFERENCE.md - Quick reference cheat sheet (349 plugins)
