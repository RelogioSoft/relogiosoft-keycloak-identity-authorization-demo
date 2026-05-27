# Terraform — Keycloak Identity & Authorization Demo

This directory contains the primary single-stack Terraform layer for the showcase.

---

## What lives here

- `bootstrap/` — one-time remote state and GitHub OIDC setup
- root stack — networking, frontend hosting, Keycloak ECS + RDS, Lambdas, API Gateway, observability
- `modules/` — reusable infrastructure modules used by the root stack

---

## Canonical entrypoints

Use these repository-level commands first:

```bash
./scripts/validate-terraform.sh
./scripts/deploy-dev.sh
./scripts/destroy-dev.sh
```

The deploy path is intentionally two-phase because API Gateway JWT authorizer configuration depends on live Keycloak discovery.

---

## Primary guides

- [Deployment Guide](../../docs/04-delivery/deployment-guide.md)
- [Deployment Guide](../../docs/04-delivery/deployment-guide.md)
- [GitHub Actions Guide](../../docs/04-delivery/github-actions-guide.md)
- [Monitoring & Alerting](../../docs/05-operations/monitoring-and-alerting.md)
