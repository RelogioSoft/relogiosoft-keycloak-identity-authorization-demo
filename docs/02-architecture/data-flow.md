# Data Flow

## Login flow

1. The SPA redirects the browser to Keycloak using OIDC Authorization Code + PKCE.
2. Keycloak authenticates the user and returns an authorization code.
3. The SPA exchanges the code for tokens and keeps them in memory.
4. The SPA uses the access token when calling the API.

## Protected API flow

1. Browser calls API Gateway with `Authorization: Bearer <JWT>`.
2. API Gateway validates token issuer and audience.
3. API Gateway forwards request context claims to the target Lambda.
4. Lambda checks scopes, tenant alignment, or admin role.
5. Lambda returns JSON responses using the shared response model.

## Failure modes

- Expired or invalid token: rejected at API Gateway with `401`
- Missing scope or tenant mismatch: rejected by business Lambda with `403`
- Keycloak unavailable during deploy: second-phase API creation is deferred until discovery responds
