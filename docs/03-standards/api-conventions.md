# API Conventions

Project-level conventions for the protected business API documented in `apis/keycloak-demo-api/openapi.yaml`.

## Contract source of truth

- OpenAPI `3.0.3` is the source of truth for public API behavior.
- Public contract changes must update the OpenAPI file before implementation is merged.
- `./scripts/validate-openapi.sh "apis/**/openapi.yaml"` is the canonical validation command.

## Route conventions

- Every operation must define `summary`, `description`, `operationId`, and tags.
- Protected routes document both `401` and `403` responses explicitly.
- `POST` operations declare request and response bodies even when the runtime logic is intentionally simple.
- Routes are versionless in the current showcase; the public base URL comes from API Gateway outputs.

## Authentication and authorization conventions

- API Gateway HTTP API performs JWT validation with the Keycloak issuer and configured audience before invoking Lambdas.
- Route-level authorization scopes are enforced at API Gateway when configured on the route.
- Business Lambdas apply role and tenant checks on top of the validated API Gateway JWT authorizer context.
- `X-Correlation-Id` is an optional troubleshooting header documented on protected operations.

## Error conventions

- Business-Lambda errors use the shared `ProblemResponse` schema.
- Gateway-managed auth failures may return a simpler payload such as `{ "message": "Unauthorized" }` or `{ "message": "Forbidden" }`.
- Documentation must distinguish gateway-managed failures from Lambda-generated failures when the payload shape differs.

## Spec linting

The OpenAPI contract is validated with Spectral on every CI run.

- Ruleset: [`tools/linting/spectral.yaml`](../../tools/linting/spectral.yaml)
- Pinned CLI: [`tools/linting/package.json`](../../tools/linting/package.json)
- Canonical command: `./scripts/validate-openapi.sh "apis/**/openapi.yaml"`

Rules enforced:

- each operation must include a `description` and an `operationId`
- protected routes must document `401` and `403` responses
- operations should document `X-Correlation-Id`
- `POST` operations must declare request bodies and error responses

These rules are intentionally lightweight — their job is to keep the contract reviewable and consistent, not to impose a heavy governance layer.

## Related documents

- [Engineering Standards](engineering-standards.md)
- [Testing Guide](../04-delivery/testing-guide.md)
