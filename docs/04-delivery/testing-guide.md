# Testing Guide

This guide covers post-deploy smoke tests and manual regression scenarios.

The smoke script requires `curl` and `jq`.

---

## Canonical smoke test

The canonical post-deploy entrypoint is:

```bash
FRONTEND_URL=https://<frontend-cloudfront-domain> \
KEYCLOAK_ISSUER=https://<keycloak-domain>/realms/demo \
API_BASE_URL=https://<api-id>.execute-api.<region>.amazonaws.com \
./scripts/smoke/smoke-test.sh
```

Required variables:

- `FRONTEND_URL`
- `KEYCLOAK_ISSUER`
- `API_BASE_URL`

Optional variables:

- `USER_TOKEN`
- `ADMIN_TOKEN`
- `KEYCLOAK_TOKEN_CLIENT_ID`
- `USER_SMOKE_USERNAME`
- `USER_SMOKE_PASSWORD`
- `ADMIN_SMOKE_USERNAME`
- `ADMIN_SMOKE_PASSWORD`
- `SMOKE_TOKEN_SCOPE`
- `TENANT_ID`
- `MISMATCH_TENANT_ID`

## Demo users vs Keycloak admin user

Do not mix up the Keycloak admin account with the imported demo users.

- Keycloak admin account
  Username: usually `admin`
  Password: `KEYCLOAK_ADMIN_PASSWORD`
  Purpose: manage Keycloak itself
- Demo realm users
  `user1 / password1`
  `admin1 / password1`
  `tenantBUser / password1`
  Purpose: generate tokens and test application behavior

For example:

- use `admin1` to get an admin-role token for `GET /admin/health`
- use `user1` for normal tenant A user flows
- use `tenantBUser` to test tenant mismatch behavior

The smoke test can now obtain tokens automatically from Keycloak when you do not pass `USER_TOKEN` and `ADMIN_TOKEN` yourself.
By default it uses:

- `smoke-test-cli` as the client id
- `user1 / password1` for the user flow
- `admin1 / password1` for the admin check

That split is intentional:

- `user1` covers the normal tenant A user flow
- `admin1` covers the admin-only health check
- `POST /orders` is expected to return `403` for the default user token because `orders:write` is granted only to the demo admin user

---

## Expected smoke-test checks

Without tokens:

- frontend returns `200`
- Keycloak discovery returns `200` and the issuer matches
- `GET /orders` returns `401`
- `GET /admin/health` returns `401`

With `USER_TOKEN`:

- `GET /orders` returns `200`
- `POST /orders` returns `403` for the default `user1` token
- `GET /tenants/{tenantId}/orders` returns `200` for the matching tenant
- `GET /tenants/{tenantId}/orders` returns `403` for the mismatched tenant

With `ADMIN_TOKEN`:

- `GET /admin/health` returns `200`

With automatic token lookup:

- the script exchanges demo credentials for access tokens via Keycloak
- no manual browser copy/paste is needed
- the deployed realm must already include the `smoke-test-cli` client
- after introducing this feature, rerun deploy once so Keycloak imports the updated realm definition

---

## Manual regression scenarios

Use these when you change contract, claims handling, or frontend auth flow:

- login redirects to Keycloak and returns to the SPA correctly
- token inspection in the browser shows expected scopes and tenant context
- missing or invalid tokens still fail at the API edge
- `POST /orders` returns `200` for `admin1` and `403` for the default `user1`
- `GET /admin/health` returns `200` for `admin1` and `403` for a non-admin user token
- destroy still empties S3 and ECR plus removes blocking secrets before Terraform destroy

---

## Related documents

- [GitHub Actions Guide](github-actions-guide.md)
- [Runbook](../05-operations/runbook.md)
