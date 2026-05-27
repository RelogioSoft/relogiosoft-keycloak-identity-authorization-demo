# Engineering Standards

Practical rules for keeping the showcase consistent as code, infrastructure, and docs evolve.

## Delivery guardrails

- Do not bypass the two-phase deploy flow when the API authorizer depends on Keycloak availability.
- Keep deploy scripts env-driven so local and CI paths stay aligned.
- Treat `scripts/` as the canonical automation surface.
- Keep local Docker assets as fallback documentation, not the primary deployment path.
- Keep `tools/` as compatibility-only wrappers; do not introduce new primary behavior there.

## API contract rules

- OpenAPI 3.0.3 is the source of truth for public API behavior.
- Protected endpoints document `401` and `403` responses explicitly.
- Standard headers include `Authorization` and optional `X-Correlation-Id`.
- Error responses use the shared `ProblemResponse` schema.
- POST operations document request and response bodies, even when the runtime handler is simple.
- Route summaries, descriptions, tags, and `operationId` values are required for reviewability.

## Platform controls

| Concern | Showcase control |
|---|---|
| Identity assurance | Keycloak as OIDC provider |
| Token validation | API Gateway JWT authorizer |
| Least privilege | Scope, role, and tenant checks in business Lambdas |
| Secret handling | AWS Secrets Manager for admin and DB credentials |
| Infrastructure consistency | Terraform modules and remote state |
| Change auditability | GitHub Actions workflows and ADRs |
| Operability | CloudWatch logs, alarms, smoke tests, and runbooks |

## Required practices

- Terraform-managed infrastructure
- Remote state with S3 and DynamoDB locking for shared environments
- GitHub Actions OIDC instead of static AWS credentials
- OpenAPI linting in CI
- Maven tests and frontend build validation in CI
- Operational runbooks for the core demo paths

## Recommended practices

- Environment-specific GitHub Actions environments
- Non-interactive deploys for repeatable automation
- ADRs for architecture-affecting changes
- Smoke tests after deployment

## Related documents

- [API Conventions](api-conventions.md)
- [Solution Architecture](../02-architecture/solution-architecture.md)
- [Deployment Guide](../04-delivery/deployment-guide.md)
- [Runbook](../05-operations/runbook.md)
