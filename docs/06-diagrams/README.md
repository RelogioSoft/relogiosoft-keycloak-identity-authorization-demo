# Diagram Index

This folder contains the C4 architecture workspace and Mermaid sequence flows for the showcase.

## Start here

- [Structurizr Guide](structurizr/README.md)
- [Mermaid Guide](mermaid/README.md)

## Diagram inventory

### C4 Architecture (Structurizr)

| File | Views |
|---|---|
| [workspace.dsl](structurizr/workspace.dsl) | System Context, Containers |

### Sequence flows (Mermaid)

| File | Description |
|---|---|
| [pkce-detail.mmd](mermaid/pkce-detail.mmd) | Full PKCE Authorization Code flow |
| [login-success.mmd](mermaid/login-success.mmd) | High-level browser login flow |
| [logout-flow.mmd](mermaid/logout-flow.mmd) | Logout with session invalidation |
| [refresh-token.mmd](mermaid/refresh-token.mmd) | Silent token refresh flow |
| [protected-api-success.mmd](mermaid/protected-api-success.mmd) | Protected API call with JWT validation |
| [tenant-mismatch-403.mmd](mermaid/tenant-mismatch-403.mmd) | Tenant mismatch rejection (ABAC) |
| [keycloak-discovery-failure.mmd](mermaid/keycloak-discovery-failure.mmd) | Keycloak discovery failure during deploy |
