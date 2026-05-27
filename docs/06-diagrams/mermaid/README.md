# Mermaid Flow Index

These Mermaid diagrams capture the key runtime, OIDC, and failure flows for the showcase.

## Flows

| File | Description |
|---|---|
| [pkce-detail.mmd](pkce-detail.mmd) | Full PKCE Authorization Code flow — code_verifier, code_challenge, state, nonce, token validation |
| [login-success.mmd](login-success.mmd) | High-level browser login flow |
| [logout-flow.mmd](logout-flow.mmd) | Logout with id_token_hint and session invalidation |
| [refresh-token.mmd](refresh-token.mmd) | Silent token refresh via refresh_token grant |
| [protected-api-success.mmd](protected-api-success.mmd) | Successful protected API call with JWT validation at API Gateway |
| [tenant-mismatch-403.mmd](tenant-mismatch-403.mmd) | Tenant mismatch rejection at Lambda (ABAC) |
| [keycloak-discovery-failure.mmd](keycloak-discovery-failure.mmd) | Failed Keycloak discovery during two-phase deploy |

## Rendering options

- GitHub and most Markdown viewers render Mermaid inline automatically
- For manual editing or export, use [Mermaid Live](https://mermaid.live/)

## Related

- [Diagram Index](../README.md)
- [Auth & Security](../../02-architecture/auth-and-security.md)
- [Keycloak Integration Guide](../../03-standards/keycloak-integration-guide.md)
- [Runbook](../../05-operations/runbook.md)
