# Frontend

The frontend is a React + Vite SPA that demonstrates hosted browser login, logout, token inspection, and protected API calls in the AWS showcase stack.

---

## Runtime targets

- static hosting: `S3`
- public delivery: `CloudFront`
- OIDC provider: Keycloak on ECS behind CloudFront
- API: API Gateway HTTP API

---

## Configuration

See [.env.example](.env.example).

Required values:

- `VITE_OIDC_AUTHORITY`
- `VITE_OIDC_ISSUER`
- `VITE_OIDC_CLIENT_ID`
- `VITE_OIDC_REDIRECT_URI`
- `VITE_OIDC_POST_LOGOUT_REDIRECT_URI`
- `VITE_API_BASE_URL`

Optional:

- `VITE_OIDC_SCOPE` default `openid orders:read orders:write`

---

## Build and deploy

```bash
(cd frontend && npm ci && npm run build)
```

To publish after Terraform has created the bucket and distribution:

```bash
FRONTEND_BUCKET_NAME=<bucket> \
FRONTEND_CLOUDFRONT_DISTRIBUTION_ID=<distribution-id> \
./scripts/deploy-frontend.sh
```

After publish, use `./scripts/smoke/smoke-test.sh` to confirm the live frontend and auth flow still align with the backend.

---

## Related docs

- [Deploy Locally](../docs/04-delivery/deploy-locally.md)
- [Testing Guide](../docs/04-delivery/testing-guide.md)
- [Runbook](../docs/05-operations/runbook.md)
