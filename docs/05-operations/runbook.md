# Operations Runbook

Primary operator entrypoint for alarms, failed smoke tests, and deployment-time readiness issues.

## Start here

1. Re-run the smoke script with the latest deploy outputs.
2. Identify which layer is failing.
3. Use the table below to jump to the right log source or scenario runbook.
4. Re-run deploy only after the root cause is fixed.

Canonical smoke-test entrypoint: see [Testing Guide — Canonical smoke test](../04-delivery/testing-guide.md#canonical-smoke-test).

## Fast triage map

| Symptom | Check first | Next document |
|---|---|---|
| Frontend URL fails | deploy summary, frontend publish, CloudFront | [Troubleshooting](troubleshooting.md) |
| Discovery fails or times out | ECS service health, ALB health, Keycloak logs | [Keycloak Discovery Failure](runbooks/keycloak-discovery-failure.md) |
| Login redirect fails | frontend OIDC values, redirect URIs, browser trace | [Login Redirect Failure](runbooks/login-redirect-failure.md) |
| API returns unexpected `401` or `403` | API access logs, token claims, route expectations | [Troubleshooting](troubleshooting.md) |
| API returns `500` | Lambda logs and integration errors | [Troubleshooting](troubleshooting.md) |
| ECS or RDS is degraded | ECS events, task logs, RDS metrics | [ECS or RDS Degradation](runbooks/ecs-rds-degradation.md) |

## Alarm map

| Alarm pattern | Meaning | First check |
|---|---|---|
| `{name_prefix}-{env}-orders-errors` | Orders Lambda invocation failures | Orders Lambda logs |
| `{name_prefix}-{env}-admin-errors` | Admin Lambda invocation failures | Admin Lambda logs |
| `{name_prefix}-{env}-api-5xx` | API Gateway server errors | API Gateway access logs |
| `{name_prefix}-{env}-ecs-cpu-high` | Keycloak ECS CPU pressure | ECS service health |
| `{name_prefix}-{env}-rds-cpu-high` | PostgreSQL CPU pressure | RDS metrics and Keycloak load |

Also treat these as operator events even without alarms:

- discovery never becomes reachable during deploy
- smoke tests fail after deploy
- frontend publish appears successful but the SPA is not reachable

## Primary log and signal sources

- CloudWatch Logs for Lambda, ECS, and API Gateway access logs
- CloudWatch alarms from `infra/terraform/modules/observability`
- deploy workflow summary outputs
- `./scripts/smoke/smoke-test.sh` results

## Response rules

- Do not keep rerunning the full deploy while the same step is still failing.
- Fix discovery, ECS, or RDS issues before retrying API or frontend checks.
- After recovery, rerun the smoke test before declaring the environment healthy.

## Incident runbooks

Scenario-specific guides for the most common failures:

- [Keycloak discovery failure](runbooks/keycloak-discovery-failure.md)
- [Login redirect failure](runbooks/login-redirect-failure.md)
- [ECS or RDS degradation](runbooks/ecs-rds-degradation.md)

## Related documents

- [Monitoring & Alerting](monitoring-and-alerting.md)
- [Troubleshooting](troubleshooting.md)
