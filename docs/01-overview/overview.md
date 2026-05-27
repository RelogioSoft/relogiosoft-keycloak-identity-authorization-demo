# Keycloak Identity & Authorization Demo — Overview

> Part of the RelogioSoft AWS Portfolio · Showcase #2

---

## What is it?

The **Keycloak Identity & Authorization Demo** is a deployable AWS showcase for identity-aware frontend and API delivery. It demonstrates how to package:

- hosted browser login with Keycloak and PKCE
- token validation at the API edge
- business authorization in backend code
- repeatable Terraform provisioning
- operator-facing deployment, monitoring, smoke-test, and runbook assets

This repository is intentionally presented as a reusable showcase starter, not just a collection of auth snippets.

---

## Why it matters

Many teams can stand up an IdP, a frontend, or an API independently. Fewer can package identity, protected APIs, backend claims enforcement, deployment automation, and operator guidance into one repeatable AWS reference. This repository is meant to prove that full-path capability.

For buyers and delivery teams, the value is not only the login flow. The value is the combined shape:

- OIDC login in a hosted SPA
- issuer and audience validation at the API edge
- role-aware and tenant-aware checks in business code
- Terraform-backed delivery paths for both engineers and CI
- smoke tests, runbooks, and alarms that make the stack operable

---

## Core capabilities

| Capability | Description |
|---|---|
| Standards-based login | Browser SPA uses OIDC Authorization Code + PKCE against Keycloak |
| Protected API edge | API Gateway HTTP API validates issuer and audience before invoking Lambdas |
| Business authorization | Lambda handlers enforce scopes, admin role, and tenant boundary checks |
| Single-stack delivery | Terraform provisions frontend hosting, identity runtime, API, and observability in one flow |
| Operator-ready packaging | CI/CD, smoke test script, monitoring guide, runbook, and troubleshooting docs are included |

---

## Tech stack

| Layer | Technology |
|---|---|
| Frontend | React 18 + Vite |
| Identity provider | Keycloak on ECS Fargate |
| Persistence | Amazon RDS PostgreSQL |
| API edge | Amazon API Gateway HTTP API JWT authorizer |
| Business backend | Java 21 AWS Lambda handlers |
| Infrastructure | Terraform 1.7+ |
| Delivery | GitHub Actions OIDC + env-driven shell scripts |
| Observability | CloudWatch logs, alarms, deployment checks |

---

## Scope

### In scope

- SPA hosting on S3 and CloudFront
- Keycloak on ECS Fargate with PostgreSQL on RDS
- API Gateway HTTP API with JWT authorizer
- Java 21 backend Lambdas
- Terraform provisioning, bootstrap state management, and CI/CD workflows
- Docs, diagrams, smoke tests, and operator runbooks

### Out of scope

- Multi-region failover
- Customer-managed Keycloak federation and external directory sync
- Full production hardening for internet-scale traffic
- Advanced policy engines beyond current JWT claims and backend checks

---

## Key endpoints

| Endpoint | Auth | Description |
|---|---|---|
| `GET /orders` | `orders:read` | Lists demo orders for the authenticated subject |
| `POST /orders` | `orders:write` | Simulates a write action |
| `GET /tenants/{tenantId}/orders` | `orders:read` + tenant match | Verifies tenant-aware access control |
| `GET /admin/health` | `admin` role | Admin-only health endpoint |

---

## Audience and use cases

### Who this is for

- Platform buyer: needs proof that identity, protected APIs, and delivery automation can work as one AWS solution
- Solution architect: needs to understand trust boundaries, service choices, and authorization points
- Delivery engineer: needs repeatable bootstrap, deploy, destroy, and validation paths
- Operator: needs enough observability and runbooks to recover common failures quickly

### Primary use cases

- demonstrate OIDC login from a hosted SPA through Keycloak
- demonstrate issuer and audience validated API access
- demonstrate tenant-aware and role-aware authorization decisions in backend code
- demonstrate how the same stack is deployed locally by engineers and remotely by GitHub Actions

---

## Where to go next

| Goal | Document |
|---|---|
| Review the system design | [Solution Architecture](../02-architecture/solution-architecture.md) |
| See engineering expectations and guardrails | [Engineering Standards](../03-standards/engineering-standards.md) |
| Deploy for the first time | [Deployment Guide](../04-delivery/deployment-guide.md) |
| See deploy and Terraform details | [Deployment Guide](../04-delivery/deployment-guide.md) |
| Operate day to day | [Runbook](../05-operations/runbook.md) |
| Render diagrams locally | [Diagram Index](../06-diagrams/README.md) |
