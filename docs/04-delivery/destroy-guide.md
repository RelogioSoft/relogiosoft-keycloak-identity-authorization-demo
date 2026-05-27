# Destroy Guide

Teardown path for environments created by this repository.

## Destroy via GitHub Actions

Actions → **Destroy** → Run workflow → type `DESTROY` → select environment `dev`.

See [GitHub Actions Guide — destroy.yml](github-actions-guide.md#destroyyml) for workflow details.

## Destroy locally

Use the same Terraform backend values as local deploy — see [Deploy Locally — Required environment](deploy-locally.md#required-environment).

```bash
AWS_REGION=eu-central-1 \
TF_STATE_BUCKET=<your-state-bucket> \
TF_STATE_LOCK_TABLE=<your-lock-table> \
TERRAFORM_BACKEND_KEY=keycloak-identity-demo/dev/terraform.tfstate \
KEYCLOAK_ADMIN_PASSWORD=<same-admin-password> \
KEYCLOAK_DB_PASSWORD=<same-db-password> \
./scripts/destroy-dev.sh
```

If you use AWS SSO or a named AWS CLI profile, prefix the command with:

```bash
AWS_PROFILE=<your-profile> AWS_SDK_LOAD_CONFIG=1
```

## What the destroy script does

1. initializes Terraform against the configured backend
2. reads outputs when they still exist
3. empties the frontend S3 bucket if present
4. empties the Keycloak ECR repository if present
5. force-deletes blocking Secrets Manager secrets
6. runs `terraform destroy`

## After destroy

- confirm the workflow or script exits successfully
- confirm the smoke-test targets are no longer reachable
- to remove bootstrap resources (S3 state bucket, DynamoDB table, OIDC role), see [Bootstrap Guide — Destroy bootstrap](bootstrap-guide.md#destroy-bootstrap)
