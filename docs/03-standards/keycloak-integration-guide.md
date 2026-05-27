# Keycloak Integration Guide

How to integrate a browser SPA and a protected backend API with Keycloak using OAuth 2.0 and OpenID Connect. This guide covers the decisions and steps that are typically needed at the start of a new project.

> This guide reflects the patterns implemented in this showcase. For how the showcase itself is deployed, see [Deployment Guide](../04-delivery/deployment-guide.md).

---

## 1. Choose the right OAuth 2.0 flow

| Client type | Recommended flow | Why |
|---|---|---|
| Browser SPA (no backend) | Authorization Code + PKCE | Cannot keep a client secret; PKCE prevents code interception |
| Server-side web app | Authorization Code (with client secret) | Secret is kept server-side, never exposed to browser |
| Machine-to-machine | Client Credentials | No user involved; service authenticates with its own identity |
| Native mobile app | Authorization Code + PKCE | Same reasoning as SPA |

**This showcase uses Authorization Code + PKCE** for the React SPA (`S256` code challenge method).

---

## 2. Configure the Keycloak realm

### Realm settings

- Set token lifetimes appropriate for your use case:
  - Access token: 5 minutes is a reasonable default for SPAs
  - Refresh token: 30 minutes (or session lifetime)
  - SSO session idle: match your UX expectations
- Enable `Proof Key for Code Exchange` enforcement on the SPA client

### Client setup — SPA (public client)

```
Client ID:        spa-client
Access type:      public (no client secret)
Standard flow:    enabled
PKCE method:      S256
Valid redirect URIs: https://your-spa-domain/*
Web origins:      https://your-spa-domain
```

- **Do not enable** implicit flow or direct access grants for a SPA
- Set `Web origins` explicitly — this controls CORS preflight responses from Keycloak's token endpoint

### Client setup — API (bearer-only)

```
Client ID:        api-client
Access type:      bearer-only
```

A bearer-only client does not participate in login flows — it exists so you can configure an audience mapper that adds the API client ID to the `aud` claim of access tokens.

### Audience mapper

Add a mapper on the SPA client that includes the API audience in the access token:

```
Mapper type:      Audience
Included audience: api-client
Add to access token: true
```

API Gateway (or your API middleware) then validates that the token's `aud` claim contains the expected value. This prevents tokens issued for one service being replayed against another.

---

## 3. Define roles and scopes

### Roles (RBAC)

Define roles at the realm level — not the client level — so they are portable across clients:

```
Realm roles:
  - admin    (administrative access)
  - user     (standard access)
```

Assign roles to users or groups. Do not rely on client-specific roles unless you have a strong reason.

### Scopes (OAuth 2.0)

Define scopes as Keycloak client scopes and map them to realm roles or user attributes:

```
Client scopes:
  - orders:read   → granted to role: user, admin
  - orders:write  → granted to role: admin
```

The SPA requests scopes at login time: `openid orders:read orders:write`. Keycloak issues only the scopes the authenticated user is permitted to receive.

---

## 4. Add tenant or organisation claims (ABAC)

For multi-tenant systems, add a custom claim to the access token using a user attribute mapper:

```
User attribute:   tenant_id
Token claim name: tenant_id
Claim type:       String
Add to access token: true
```

Set `tenant_id` as a user attribute in Keycloak. The backend then reads this claim and enforces tenant boundaries in business logic — not just at the API edge.

---

## 5. Implement the SPA login flow

The Authorization Code + PKCE flow from a SPA:

```
1. Generate code_verifier (random 43–128 char string)
2. Derive code_challenge = BASE64URL(SHA256(code_verifier))
3. Redirect browser to:
   GET /realms/{realm}/protocol/openid-connect/auth
     ?response_type=code
     &client_id=spa-client
     &redirect_uri=https://your-spa-domain/callback
     &scope=openid orders:read orders:write
     &state=<random>
     &nonce=<random>
     &code_challenge=<code_challenge>
     &code_challenge_method=S256

4. User authenticates at Keycloak login page
5. Browser redirected back to redirect_uri with ?code=...&state=...

6. Verify state matches what was stored before redirect
7. Exchange code for tokens:
   POST /realms/{realm}/protocol/openid-connect/token
     grant_type=authorization_code
     &code=<code>
     &redirect_uri=https://your-spa-domain/callback
     &client_id=spa-client
     &code_verifier=<code_verifier>

8. Validate ID token: check iss, aud, exp, nonce
9. Store access_token and refresh_token in memory
```

---

## 6. Implement the refresh token flow

When the access token expires, use the refresh token to get a new one without redirecting the user:

```
POST /realms/{realm}/protocol/openid-connect/token
  grant_type=refresh_token
  &refresh_token=<refresh_token>
  &client_id=spa-client
```

For token storage options, risks, and production recommendations, see [Auth & Security — Token storage and refresh](../02-architecture/auth-and-security.md#token-storage-and-refresh).

---

## 7. Protect the API

### At the API edge (API Gateway / reverse proxy)

Configure JWT validation with:
- `issuer`: the Keycloak realm URL (`https://<keycloak>/realms/<realm>`)
- `audience`: the API client ID (matches the audience mapper you configured)

API Gateway resolves the JWKS endpoint from the issuer's discovery document automatically. It rejects requests with expired, unsigned, or mismatched tokens before they reach your backend.

### In backend business logic

Never re-validate the JWT signature in Lambda or your backend service — rely on the validated context from the API edge. Do enforce authorization rules in code:

```java
// Scope check
if (!AuthorizationUtils.hasScope(user, "orders:read")) {
    return forbidden("Missing required scope: orders:read");
}

// Role check
if (!AuthorizationUtils.hasRole(user, "admin")) {
    return forbidden("Admin role required");
}

// Tenant check (ABAC)
if (!AuthorizationUtils.tenantMatches(user, requestedTenantId)) {
    return forbidden("Tenant mismatch");
}
```

This separation of concerns is intentional:
- The API edge enforces that a valid, unexpired JWT from the right issuer and audience was presented
- Business logic enforces what the authenticated identity is allowed to do

---

## 8. Configure CORS

CORS errors are one of the most common integration failures. Configure each layer separately:

### Keycloak

Set `Web origins` on the SPA client to the exact origin of your SPA (e.g. `https://your-spa-domain`). Keycloak uses this to allow CORS preflight requests to its token endpoint.

Do not use `*` in production — it bypasses the origin check.

### API Gateway

Configure CORS on the HTTP API:

```hcl
cors_configuration {
  allow_origins = ["https://your-spa-domain"]
  allow_methods = ["GET", "POST", "OPTIONS"]
  allow_headers = ["Authorization", "Content-Type"]
  max_age       = 300
}
```

### CloudFront (frontend)

CloudFront does not add CORS headers to API responses — it passes them through from the origin. Ensure your API Gateway CORS configuration is correct before debugging CloudFront behaviour.

---

## 9. Common mistakes and how to avoid them

| Mistake | Symptom | Fix |
|---|---|---|
| Audience not configured | API returns `401` even with a valid Keycloak token | Add an audience mapper to the SPA client; set audience in API JWT authorizer config |
| Redirect URI mismatch | Login fails with `invalid_redirect_uri` | Add the exact redirect URI to Keycloak client's valid redirect list; avoid trailing slash differences |
| CORS not set on Keycloak `Web origins` | Token endpoint request fails with CORS error in browser | Set `Web origins` on the SPA client in Keycloak |
| CORS not set on API Gateway | API call from SPA fails with CORS error | Configure `cors_configuration` on the HTTP API |
| Client secret on a SPA client | Secret leaked in browser source | Use `access type: public` for SPA clients; keep secrets only on server-side clients |
| Scopes not mapped to user | Token missing expected scope | Check client scope assignments and user role assignments in Keycloak |
| Token stored in `localStorage` | Refresh token exposed to XSS | Store in memory; use BFF pattern for production persistence |
| Nonce not validated | Replay attack vector on ID token | Always validate the `nonce` claim in the ID token against the value stored before redirect |

---

## Related documents

- [Auth & Security](../02-architecture/auth-and-security.md)
- [Data Flow](../02-architecture/data-flow.md)
- [Troubleshooting](../05-operations/troubleshooting.md)
- [Login Redirect Failure runbook](../05-operations/runbooks/login-redirect-failure.md)
