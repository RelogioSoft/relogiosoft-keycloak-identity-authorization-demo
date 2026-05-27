# ADR-0002: Use API Gateway HTTP API JWT Authorizer

## Status
Accepted

## Context

The API needs issuer and audience validation without custom token validation code in every Lambda.

## Decision

Use the built-in API Gateway HTTP API JWT authorizer and pass validated claims to the Java Lambdas.

## Consequences

- Invalid or expired tokens are rejected at the edge
- Backend code focuses on scopes, roles, and tenant checks
- Deployment must wait until the Keycloak issuer is reachable
