# Troubleshooting

Symptom-to-next-step guide for common failures.

For the main operator flow, start with the [Runbook](runbook.md).

## Quick triage map

| Symptom | Likely cause | Next step |
|---|---|---|
| Frontend URL does not load | Frontend publish failed or CloudFront is stale | Check deploy summary, then rerun the smoke script |
| Discovery endpoint does not respond | Keycloak ECS rollout failed, ALB health issue, or origin mismatch | [Keycloak Discovery Failure](runbooks/keycloak-discovery-failure.md) |
| Login redirects incorrectly | SPA OIDC values or Keycloak redirect URIs are wrong | [Login Redirect Failure](runbooks/login-redirect-failure.md) |
| Protected API returns unexpected `401` | Missing token, invalid token, or JWT authorizer drift | Check API access logs and token claims |
| Protected API returns unexpected `403` | Missing scope, missing role, or tenant mismatch | Recheck claims and route behavior |
| API returns `500` | Lambda error or integration failure | Inspect Lambda logs and API access logs |
| Destroy path fails | Bucket, ECR, or secret cleanup did not finish cleanly | Fix the blocker, then rerun the documented destroy path |

## Common checks

- rerun the smoke script with the same deploy outputs
- inspect the workflow summary for the selected environment and generated URLs
- check the most specific log source first: frontend, Keycloak, API, then RDS

## When to stop retrying

Stop rerunning deploy when:

- discovery is still failing
- ECS or RDS alarms are active
- the smoke script is consistently failing on the same step

Switch to the relevant scenario runbook and fix the root cause first.

## CORS failures

CORS errors appear in the browser console, not in server logs. They are almost always a configuration mismatch between the SPA origin and what Keycloak or API Gateway is allowing.

### Symptom: CORS error on Keycloak token endpoint

```
Access to fetch at 'https://<keycloak>/realms/demo/protocol/openid-connect/token'
from origin 'https://<spa>' has been blocked by CORS policy
```

**Cause:** `Web origins` on the Keycloak SPA client does not include the SPA's origin.

**Fix:** In Keycloak admin → Clients → `spa-client` → Settings → Web origins, add the exact SPA origin (e.g. `https://your-spa-domain`). Do not use `+` (derives from redirect URIs) in production — set it explicitly.

### Symptom: CORS error on API Gateway

```
Access to fetch at 'https://<api-id>.execute-api.../orders'
from origin 'https://<spa>' has been blocked by CORS policy
```

**Cause:** The `cors_configuration` on the API Gateway HTTP API does not include the SPA's origin, or the `Authorization` header is not in `allow_headers`.

**Fix:** Verify the `cors_configuration` in `infra/terraform/modules/api-http/main.tf` includes `allow_origins` with the SPA's CloudFront domain and `allow_headers` contains `Authorization` and `Content-Type`.

Redeploy Terraform after any CORS configuration change — API Gateway CORS settings are not hot-reloadable.

### Symptom: preflight `OPTIONS` request returns `403`

**Cause:** API Gateway is rejecting the preflight before the CORS configuration is evaluated, usually because the JWT authorizer is applied to `OPTIONS` requests.

**Fix:** Ensure `OPTIONS` routes are excluded from JWT authorizer enforcement — preflight requests do not carry an `Authorization` header by default.

### Debugging tip

Use browser DevTools → Network → filter by the failing request → inspect the `Response Headers`. A correct CORS response includes:

```
Access-Control-Allow-Origin: https://your-spa-domain
Access-Control-Allow-Headers: Authorization, Content-Type
```

If these headers are absent, the issue is in the server configuration, not the browser.

---

## Related documents

- [Runbook](runbook.md)
- [Monitoring & Alerting](monitoring-and-alerting.md)
- [Incident Runbooks](runbook.md#incident-runbooks)
