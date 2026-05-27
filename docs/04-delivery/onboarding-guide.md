# Onboarding Guide

Use this repository when you need a reference implementation for identity-aware frontend and API delivery on AWS. Treat it like a showcase starter: the code, docs, deploy flow, and operator surface are all part of the product.

---

## Working rules

When extending the showcase:

- update the OpenAPI contract before changing public API behavior
- keep `scripts/` as the canonical automation surface
- update deployment docs when the env contract or deploy sequence changes
- update smoke tests when auth behavior, routes, or outputs change
- record architecture-affecting decisions as ADRs
- keep monitoring, runbook, and troubleshooting docs aligned with real alarms and failure modes

---

## Common extension points

- add more protected routes to the Java backend
- extend Keycloak realm or client configuration
- add more frontend flows against the same issuer and API base URL
- harden alarms, dashboards, or deployment checks
- expand the smoke-test script or move it into post-deploy automation later

---

## Before you open a PR

Run the validation commands from the root README (`## Validate locally`) before opening a PR.

If your change affects deployed behavior, also update [Testing Guide](testing-guide.md) and the relevant operations docs.
