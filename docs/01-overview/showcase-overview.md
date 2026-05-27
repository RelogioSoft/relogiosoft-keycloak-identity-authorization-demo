# Showcase Overview

> Part of the RelogioSoft AWS Portfolio · Showcase #2

---

## RelogioSoft AWS Portfolio

The RelogioSoft portfolio is a collection of production-shaped AWS showcases. Each one is:

- **Deployable** — every showcase runs end-to-end on real AWS infrastructure
- **Documented** — architecture, delivery, operations, and runbooks are included
- **Operator-ready** — smoke tests, alarms, and incident playbooks ship with the code
- **Independently useful** — each showcase covers a distinct delivery pattern

The portfolio is designed to demonstrate full-path engineering capability: not just the implementation, but the delivery automation, observability, and documentation that make a solution supportable in production.

---

## This showcase: #2 — Keycloak Identity & Authorization Demo

### What it is

A deployable AWS reference for identity-aware full-stack delivery. It covers the entire path from browser login to backend authorization checks, packaged with Terraform automation and operator documentation.

### What makes it useful

Most identity implementations cover login and token issuance. This showcase goes further:

- token validation at the API edge (API Gateway JWT authorizer)
- scope, role, and tenant enforcement inside Lambda business code
- PKCE-secured login from a React SPA
- CI/CD with GitHub Actions OIDC — no long-lived AWS credentials
- two-phase Terraform deployment that accounts for circular dependencies between Keycloak and API Gateway
- smoke tests, runbooks, and CloudWatch alarms included as first-class deliverables

For the full tech stack breakdown, see [Overview](overview.md).

---

## Portfolio map

| # | Showcase | Core pattern |
|---|---|---|
| 1 | [API Governance Assistant](https://github.com/RelogioSoft/relogiosoft-api-governance-assistant) | RAG pipeline on Bedrock with Keycloak auth and governance document retrieval |
| **2** | **Keycloak Identity & Authorization Demo** (this repo) | **OIDC login, protected APIs, and claims-aware backend authorization on AWS** |

---

## Intended audiences

**Platform buyer or delivery lead**
Needs proof that identity, protected APIs, and delivery automation can be packaged together and run on AWS. This showcase provides that proof in deployable form.

**Solution architect**
Needs to understand trust boundaries, authorization layers, Terraform module structure, and CI/CD model before committing to an approach in a new project.

**Delivery engineer**
Needs a working bootstrap, deploy, destroy, and validation path from day one, without having to figure out the sequencing of Terraform dependencies or GitHub Actions OIDC setup.

**Operator**
Needs enough documentation and tooling to diagnose and recover common failures — CloudWatch alarms to detect them, a runbook to act on them, and incident playbooks for the specific failure modes that occur most often with Keycloak on ECS.

---

## Where to go next

| Goal | Document |
|---|---|
| Understand the system design | [Solution Architecture](../02-architecture/solution-architecture.md) |
| Understand the business case | [Business Value](business-value.md) |
| Deploy for the first time | [Deployment Guide](../04-delivery/deployment-guide.md) |
| See a button-push walkthrough | [Non-Technical Deployment Guide](../04-delivery/non-technical-deployment-guide.md) |
| Operate the environment | [Runbook](../05-operations/runbook.md) |
