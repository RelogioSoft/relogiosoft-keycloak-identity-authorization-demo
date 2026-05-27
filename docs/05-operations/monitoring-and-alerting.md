# Monitoring & Alerting

Signal reference for the showcase runtime.

Operational triage starts in the [Runbook](runbook.md).

## Alarm inventory

| Alarm pattern | Signal | Source | Threshold |
|---|---|---|---|
| `{name_prefix}-{env}-orders-errors` | Orders Lambda invocation failures | `AWS/Lambda` | `Errors > 0` in `5m`, `1` evaluation period |
| `{name_prefix}-{env}-admin-errors` | Admin Lambda invocation failures | `AWS/Lambda` | `Errors > 0` in `5m`, `1` evaluation period |
| `{name_prefix}-{env}-api-5xx` | API Gateway server errors | `AWS/ApiGateway` | `5xx > 5` in `5m`, `1` evaluation period |
| `{name_prefix}-{env}-ecs-cpu-high` | Keycloak ECS CPU pressure | `AWS/ECS` | `CPUUtilization > 80` for `2 x 5m` periods |
| `{name_prefix}-{env}-rds-cpu-high` | Keycloak PostgreSQL CPU pressure | `AWS/RDS` | `CPUUtilization > 80` for `2 x 5m` periods |

## Deployment-time gates

These are not CloudWatch alarms, but they still define healthy deploy behavior:

- Keycloak discovery becomes reachable before the final API phase
- frontend URL becomes reachable after publish
- `./scripts/smoke/smoke-test.sh` passes after deploy

## Primary signal sources

- CloudWatch Logs for Lambda, ECS, and API Gateway
- CloudWatch alarms from `infra/terraform/modules/observability`
- deploy workflow summary outputs
- smoke-test results

## Implementation notes

- Alarm missing data is treated as `notBreaching` in the current Terraform module.
- API Gateway access logs are written to `/aws/apigateway/{name_prefix}-http-api`.

## Related documents

- [Runbook](runbook.md)
- [Troubleshooting](troubleshooting.md)
- [Incident Runbooks](runbook.md#incident-runbooks)
