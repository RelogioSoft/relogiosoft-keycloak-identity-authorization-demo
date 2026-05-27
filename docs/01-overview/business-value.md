# Business Value

> Part of the RelogioSoft AWS Portfolio · Showcase #2

---

## The problem this solves

Most AWS projects need identity, protected APIs, and delivery automation. Building them from scratch costs weeks, generates inconsistent results, and leaves teams without the operator tooling they need to run the stack in production.

Common failure modes:

- Identity and API protection are built separately and never properly integrated
- Deployment automation exists but is undocumented and fragile
- There are no runbooks, so every incident is a first-time problem
- Authorization is done once in a middleware layer and never enforced in business code

This showcase demonstrates how to package all of that as a single, deployable, documented reference.

---

## What it delivers

### For a platform buyer or delivery lead

| Capability | What it proves |
|---|---|
| Identity-aware SPA | OIDC login from a React SPA through Keycloak with PKCE — no custom auth code |
| Protected API edge | API Gateway validates issuer and audience before a Lambda is ever invoked |
| Business authorization | Role and tenant checks live inside Lambda handlers, not only at the edge |
| Single-stack delivery | Terraform provisions the full stack in one flow — no manual AWS console steps |
| Operator readiness | Runbooks, smoke tests, and CloudWatch alarms are included, not bolted on later |

### For a solution architect

This repository answers the questions that usually take a week to answer in a new project:

- Where does token validation happen, and at what layer?
- How is tenant isolation enforced in backend code?
- How does a CI/CD pipeline deploy to AWS without long-lived credentials?
- What does a repeatable destroy path look like?
- How are Lambda artifacts versioned and shipped to Terraform?

---

## Accelerator value

This showcase is designed to save 3–5 days of scaffolding work on a new AWS project that needs:

- a hosted SPA with OIDC login
- a protected API tier with JWT validation
- Java backend handlers with claims-aware authorization
- Terraform-managed infrastructure with CI/CD
- an operator-ready deployment package

The patterns here are not toy examples. They reflect the same decisions made in production delivery work: two-phase Terraform deployment, OIDC-based GitHub Actions credentials, scope and role enforcement in Lambda code, and documentation structured for both engineers and operators.

---

For portfolio context and audience guide, see [Showcase Overview](showcase-overview.md).
