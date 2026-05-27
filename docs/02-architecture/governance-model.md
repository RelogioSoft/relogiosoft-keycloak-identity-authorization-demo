# Governance Model

## Ownership

- Platform/infrastructure: `infra/terraform`, CI/CD workflows, bootstrap stack
- Identity runtime: `infra/keycloak` plus Keycloak ECS module
- API contract and behavior: `apis/keycloak-demo-api`, `backend/`
- SPA behavior and UX: `frontend/`

## Change expectations

- Public contract changes must update the OpenAPI spec and testing docs
- Deployment behavior changes must update scripts and the GitHub Actions guide
- Architecture-affecting decisions should be recorded as ADRs
- Operational assumptions should be reflected in runbooks and monitoring docs

## Decision logging

Use the ADR helper script in [scripts/generate-adr.sh](../../scripts/generate-adr.sh) for material design changes.
