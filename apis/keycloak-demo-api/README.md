# Keycloak Demo API

This directory contains the OpenAPI contract for the protected business API exposed through API Gateway.

---

## Routes

- `GET /orders` — list orders for the current subject
- `POST /orders` — create an order for the current subject
- `GET /tenants/{tenantId}/orders` — tenant-aware read path
- `GET /admin/health` — admin-only health endpoint

---

## Validation path

Lint the contract with the repository-standard command:

```bash
./scripts/validate-openapi.sh "apis/**/openapi.yaml"
```

After deployment, verify runtime behavior with:

```bash
FRONTEND_URL=https://<frontend-cloudfront-domain> \
KEYCLOAK_ISSUER=https://<keycloak-domain>/realms/demo \
API_BASE_URL=https://<api-id>.execute-api.<region>.amazonaws.com \
./scripts/smoke/smoke-test.sh
```

---

## Related docs

- [OpenAPI contract](openapi.yaml)
- [API Conventions](../../docs/03-standards/api-conventions.md)
- [Testing Guide](../../docs/04-delivery/testing-guide.md)
