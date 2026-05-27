# Infra

The `infra/` directory contains the AWS provisioning assets, the Keycloak container build context, and local troubleshooting fallback resources.

---

## Main sections

- [terraform](terraform) — primary single-stack Terraform deployment path
- [keycloak](keycloak) — custom Keycloak image and realm templating assets
- [local](local) — local-only troubleshooting assets

---

## What the infrastructure layer is responsible for

The main stack provisions:

- networking and security groups
- frontend hosting through S3 and CloudFront
- Keycloak on ECS Fargate with RDS PostgreSQL
- orders and admin Lambdas
- API Gateway HTTP API with JWT authorizer
- CloudWatch alarms for key runtime components

The bootstrap stack provisions the remote state bucket, lock table, and GitHub Actions OIDC role.

---

## Related docs

- [Terraform Guide](terraform/README.md)
- [Deployment Architecture](../docs/02-architecture/deployment-architecture.md)
- [Deployment Guide](../docs/04-delivery/deployment-guide.md)
