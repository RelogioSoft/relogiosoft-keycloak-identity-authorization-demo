# Runbook: ECS or RDS Degradation

## Symptoms

- ECS service does not stabilize
- Keycloak responds with database-related failures
- API auth path breaks because the issuer is unavailable

## Checks

- Inspect ECS service events
- Inspect task logs
- Check RDS status and security group connectivity
- Confirm Secrets Manager values exist and were not removed prematurely

## Recovery

- Restore database connectivity or credentials
- Force a fresh ECS deployment after the dependency issue is resolved
- Repeat Keycloak discovery verification before enabling or reusing the API
