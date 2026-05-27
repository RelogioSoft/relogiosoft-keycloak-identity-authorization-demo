# ADR-0001: Run Keycloak on ECS Fargate with PostgreSQL on RDS

## Status
Accepted

## Context

The showcase needs a standards-based identity provider that can be deployed into the same AWS story as the SPA and APIs.

## Decision

Run Keycloak in ECS Fargate behind ALB and CloudFront, with PostgreSQL on RDS for persistence.

## Consequences

- We demonstrate a full identity tier, not a mocked IdP
- The stack needs container build/push and database provisioning steps
- Operational docs must include Keycloak and RDS failure scenarios
