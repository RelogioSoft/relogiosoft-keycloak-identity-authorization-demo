# Auth & Security

## Standards covered

This showcase implements both **OAuth 2.0** (authorization framework) and **OpenID Connect** (identity layer on top of OAuth 2.0).

| Standard | Role in this showcase |
|---|---|
| OAuth 2.0 (RFC 6749 / RFC 7636) | Authorization Code flow with PKCE; scope-based access control; access and refresh tokens |
| OpenID Connect 1.0 | Identity layer — ID token, issuer discovery, userinfo endpoint, nonce validation |
| JWT (RFC 7519) | Token format for both access and ID tokens |
| JWKS (RFC 7517) | Keycloak publishes a JWKS endpoint; API Gateway uses it for signature verification |

For a step-by-step guide on applying these patterns in a new project, see [Keycloak Integration Guide](../03-standards/keycloak-integration-guide.md).

---

## Authentication model

- Keycloak is the source of identity and the OAuth 2.0 / OIDC authorization server
- The SPA uses **OIDC Authorization Code + PKCE** (`S256` code challenge method)
- API Gateway performs JWT validation using the Keycloak issuer and audience before any Lambda is invoked
- The backend Lambdas trust only the validated claims context produced by API Gateway — they never re-validate the JWT signature

---

## Authorization model

| Endpoint | Required scope / role | Enforcement point |
|---|---|---|
| `GET /orders` | `orders:read` scope | Lambda — scope check |
| `POST /orders` | `orders:write` scope | Lambda — scope check |
| `GET /tenants/{tenantId}/orders` | `orders:read` + `tenant_id` claim match | Lambda — scope + ABAC check |
| `GET /admin/health` | `admin` role | Lambda — role check |

The SPA requests scopes `openid orders:read orders:write` at login. Keycloak issues only the scopes the client is permitted to request for the authenticated user.

---

## JWT validation

### Issuer and audience

API Gateway validates every inbound token against:

- **Issuer** — must match `https://<keycloak-domain>/realms/demo`
- **Audience** — must contain the configured `api` audience value

Tokens that fail either check are rejected with `401` before reaching any Lambda.

### Signature verification via JWKS

API Gateway resolves Keycloak's JWKS endpoint from the issuer's OpenID Connect discovery document (`/.well-known/openid-configuration`). It fetches the public key set and caches it automatically.

**Key rotation behaviour:**
- Keycloak supports multiple active signing keys simultaneously — old tokens signed with a rotated key remain valid until they expire
- API Gateway refreshes its JWKS cache when it encounters a key ID (`kid`) it does not recognise
- To rotate keys: add a new signing key in Keycloak's realm settings, set it as the active key, and let the old key expire or disable it after existing tokens have expired
- No code changes are required — API Gateway picks up the new key on next cache refresh

---

## Token storage and refresh

### In-memory storage (this showcase)

Access and refresh tokens are held in React component state (memory). They are never written to `localStorage` or `sessionStorage` beyond the transient PKCE state and nonce values used during the login redirect.

**Why in-memory:**

| Storage | XSS risk | CSRF risk | Notes |
|---|---|---|---|
| `localStorage` | High — any script on the page can read it | Low | Not recommended for tokens |
| `sessionStorage` | High — same origin scripts can read it | Low | Slightly better scope, still readable |
| In-memory (state) | Low — not accessible from other scripts | Low | Lost on page refresh; acceptable for demos |
| HttpOnly cookie | None — not readable from JS | Requires CSRF protection | Production recommendation for SPAs needing persistence |

**For production SPAs:** use a backend-for-frontend (BFF) pattern or HttpOnly cookies with `SameSite=Strict` to hold the refresh token. Never store refresh tokens in `localStorage`.

### Refresh token flow

The SPA holds the refresh token in memory and uses it to silently re-acquire access tokens when they expire. The refresh grant is a standard OAuth 2.0 token endpoint call — no redirect is required.

---

## Security controls

| Concern | Control |
|---|---|
| Token forgery | JWKS signature verification at API Gateway |
| Token replay across audiences | Audience claim enforced at API Gateway |
| Scope overstep | Scope checked in Lambda before business logic |
| Role escalation | Role checked in Lambda before admin operations |
| Tenant boundary crossing | `tenant_id` claim matched against route parameter in Lambda |
| Credential exposure | Keycloak admin and DB passwords in AWS Secrets Manager |
| Network isolation | RDS in private subnets; ECS and RDS separated by security groups |
| Transport security | HTTPS-only via CloudFront and API Gateway |
| CI credential hygiene | GitHub Actions OIDC — no long-lived AWS credentials |

---

## Current limitations

- Single-region deployment — no cross-region failover
- WAF is not included in the current runtime stack
- Keycloak realm hardening reflects baseline showcase defaults, not a full enterprise operating model
- Token exchange and impersonation flows are not implemented
