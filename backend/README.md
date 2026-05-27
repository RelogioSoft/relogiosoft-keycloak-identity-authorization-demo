# Backend

The backend is a multi-module Maven project for Java 21 AWS Lambda handlers. It keeps JWT validation at the API edge and applies business authorization in code using the API Gateway JWT authorizer context.

---

## Modules

- [common](common) — shared auth helpers, DTOs, request-context parsing, and HTTP response builders
- [orders-lambda](orders-lambda) — `GET /orders`, `POST /orders`, `GET /tenants/{tenantId}/orders`
- [admin-lambda](admin-lambda) — `GET /admin/health`

---

## Authorization model

API Gateway validates the JWT first. The Lambda handlers then enforce:

- `orders:read` for `GET /orders`
- `orders:write` for `POST /orders`
- `orders:read` plus tenant match for `GET /tenants/{tenantId}/orders`
- `admin` role for `GET /admin/health`

---

## Build and test

```bash
./scripts/build-backend.sh
(cd backend && mvn test)
```

Artifacts consumed by Terraform:

- `backend/orders-lambda/target/orders-lambda.jar`
- `backend/admin-lambda/target/admin-lambda.jar`

---

## Related docs

- [Solution Architecture](../docs/02-architecture/solution-architecture.md)
- [Testing Guide](../docs/04-delivery/testing-guide.md)
- [Runbook](../docs/05-operations/runbook.md)
- [API contract](../apis/keycloak-demo-api/openapi.yaml)
