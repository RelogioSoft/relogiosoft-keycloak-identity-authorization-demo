# Runbook: Keycloak Discovery Failure

## Symptoms

- Deploy script times out waiting for `/.well-known/openid-configuration`
- API phase cannot be enabled because issuer validation cannot succeed

## Checks

- Verify ECS service is stable
- Check ALB target health
- Check CloudFront origin and DNS propagation
- Review Keycloak container logs for startup or realm import failures

## Recovery

- Fix the Keycloak runtime issue first
- Re-run the ECS rollout if a new image was pushed
- Re-run the final deploy phase only after discovery responds
