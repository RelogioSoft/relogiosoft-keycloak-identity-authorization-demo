# Deployment Architecture

## AWS runtime topology

- SPA assets: S3 + CloudFront
- Identity tier: CloudFront + ALB + ECS Fargate Keycloak tasks
- Persistence: RDS PostgreSQL
- API tier: API Gateway HTTP API + Java Lambdas
- Observability: CloudWatch logs, CloudWatch alarms, deployment checks, smoke tests

## Deployment sequence

1. Bootstrap remote Terraform state and GitHub Actions OIDC access
2. Apply the main stack with `deploy_api_http=false`
3. Build and push the Keycloak image if using Terraform-managed ECR
4. Force ECS rollout and wait for Keycloak discovery
5. Apply the main stack with `deploy_api_http=true`
6. Build and publish frontend assets
7. Run `./scripts/smoke/smoke-test.sh`

## Why the two-phase deploy exists

The API Gateway JWT authorizer needs a live issuer URL and a reachable discovery document. The stack therefore creates identity infrastructure first, waits for Keycloak discovery to respond, and only then enables the HTTP API routes protected by JWT authorizer configuration.

## Related docs

- [Deployment Guide](../04-delivery/deployment-guide.md)
- [Deployment Guide](../04-delivery/deployment-guide.md)
- [GitHub Actions Guide](../04-delivery/github-actions-guide.md)
- [Runbook](../05-operations/runbook.md)
