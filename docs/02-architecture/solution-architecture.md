# Solution Architecture

## Context

This showcase combines a public browser application, a dedicated identity provider, and a protected API stack into one deployable AWS reference.

## Components

- `frontend/` — React SPA built with Vite and deployed to `S3 + CloudFront`
- `infra/keycloak/` — custom Keycloak image assets used by ECS
- `infra/terraform/modules/keycloak-ecs` — ALB, ECS Fargate, RDS, secrets, and public Keycloak URL
- `infra/terraform/modules/api-http` — HTTP API, routes, integrations, and JWT authorizer
- `backend/` — Java business Lambdas for orders and admin operations

## Trust boundaries

- Browser-to-Keycloak: user authentication and PKCE authorization code flow
- Browser-to-API Gateway: bearer token presentation
- API Gateway-to-Lambda: validated claims forwarded through request context
- ECS-to-RDS: internal service-to-database communication

## Key architectural choices

- Keep token validation at API Gateway and business authorization in Lambdas
- Use a two-phase Terraform deploy because the API authorizer depends on a live Keycloak issuer
- Treat the repo as a reusable showcase package with explicit docs, ADRs, and scripts
