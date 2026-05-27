# Demo Script

![Frontend demo after login and API calls](images/demo-ui-after-login-and-api-calls.png)

The screenshot below is a good midpoint in the walkthrough: the user is already logged in, token inspection panels are visible, and the API response area shows both allowed and denied calls.

## Suggested walkthrough

1. Start with the [root README](../../README.md) and position the repo as an AWS-first identity showcase.
2. Open [Solution Architecture](../02-architecture/solution-architecture.md) and explain the hosted SPA, Keycloak, API Gateway, and Java Lambdas.
3. Show the OpenAPI contract at [apis/keycloak-demo-api/openapi.yaml](../../apis/keycloak-demo-api/openapi.yaml).
4. Walk through login in the SPA and highlight PKCE plus in-memory token storage.
5. Call `GET /orders` with `user1` and show the successful read path.
6. Call `POST /orders` with `user1` and note the expected `403`, then repeat with `admin1` to show the successful write path.
7. Show tenant-scoped behavior using `GET /tenants/{tenantId}/orders`.
8. Show admin-only behavior using `GET /admin/health` with `admin1`.
9. Close with [GitHub Actions Guide](../04-delivery/github-actions-guide.md) and [Monitoring & Alerting](../05-operations/monitoring-and-alerting.md).

## Talking points

- Identity is not bolted on after deployment; it is part of the platform shape.
- API validation and business authorization are deliberately separated.
- The repo now documents delivery, operations, and decision history, not only implementation details.
