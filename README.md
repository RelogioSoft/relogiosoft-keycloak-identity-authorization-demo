# Keycloak Identity & Authorization Demo on AWS

[![CI](https://github.com/RelogioSoft/relogiosoft-keycloak-identity-authorization-demo/actions/workflows/ci.yml/badge.svg)](https://github.com/RelogioSoft/relogiosoft-keycloak-identity-authorization-demo/actions/workflows/ci.yml)
[![Terraform](https://img.shields.io/badge/Terraform-1.7+-purple)](https://www.terraform.io/)
[![Java](https://img.shields.io/badge/Java-21-orange)](https://adoptium.net/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Reference implementation for **OAuth 2.0 + OpenID Connect** identity, protected APIs, and full-stack AWS delivery automation — packaged as a deployable showcase with runbooks, smoke tests, and operator guides.

> Part of the [RelogioSoft AWS Portfolio](https://github.com/RelogioSoft) · Showcase #2

## Start here

| Goal | Document |
|---|---|
| Understand what this does | [Overview](docs/01-overview/overview.md) |
| Review the system design | [Solution Architecture](docs/02-architecture/solution-architecture.md) |
| Understand auth and security | [Auth & Security](docs/02-architecture/auth-and-security.md) |
| Integrate SPA + API with Keycloak | [Keycloak Integration Guide](docs/03-standards/keycloak-integration-guide.md) |
| Deploy for the first time | [Deployment Guide](docs/04-delivery/deployment-guide.md) |
| Run tests and smoke checks | [Testing Guide](docs/04-delivery/testing-guide.md) |
| Operate the environment | [Runbook](docs/05-operations/runbook.md) |
| Browse all docs | [Documentation Index](docs/README.md) |

## Deploy

For the shortest first-time path, start with the [Deployment Guide](docs/04-delivery/deployment-guide.md).

For a button-push walkthrough with no CLI required, see the [Non-Technical Deployment Guide](docs/04-delivery/non-technical-deployment-guide.md).

## Validate locally

```bash
./scripts/validate-openapi.sh "apis/**/openapi.yaml"
./scripts/validate-terraform.sh
(cd backend && mvn test)
(cd frontend && npm ci && npm run build)
```

## Repository layout

```text
apis/       OpenAPI contract
backend/    Java 21 Lambda modules (common, orders, admin)
frontend/   React + Vite SPA
docs/       Architecture, delivery, operations, and diagram guides
infra/      Terraform stack, Keycloak image assets, local fallback assets
scripts/    Deploy, destroy, validation, and smoke-test entrypoints
tools/      Pinned OpenAPI linting tooling
```

## This is Showcase #2

This repository is part of the RelogioSoft AWS portfolio — a series of production-grade reference implementations. It ships as Accelerator #2 — a reusable reference for implementing OAuth 2.0 + OIDC identity, protected APIs, and claims-aware authorization on AWS, saving 3–5 days of architecture, implementation, and documentation work.

See [docs/01-overview/showcase-overview.md](docs/01-overview/showcase-overview.md) for portfolio context.

## License

MIT — see [LICENSE](LICENSE).

---

*Built by [RelogioSoft](https://relogiosoft.com) · AWS Showcase Portfolio · Showcase #2*
