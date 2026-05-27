# Deploy Locally

Alternative deployment path from a workstation.

## Prerequisites

### Tools required

| Tool | Why it is needed |
|---|---|
| Node.js + npm | frontend build and OpenAPI lint tooling |
| Java 21 + Maven | backend tests and packaging |
| Terraform `1.7+` | Terraform validation and deploy |
| AWS CLI | bootstrap, deploy, destroy, and Terraform backend access |
| Docker | required only when building the Keycloak image locally; not needed when `KEYCLOAK_IMAGE_URI` is supplied |
| `curl` + `jq` | smoke test script |

### Bootstrap

Complete the [Bootstrap Guide](bootstrap-guide.md) first.

Why: even local deploys use the shared Terraform backend in AWS (`S3` + `DynamoDB`).
The GitHub Actions OIDC role is not used in this path.

### Local fallback assets

`infra/local/` contains a standalone `docker-compose.yml` and realm export for troubleshooting only. Do not treat it as the primary deploy path.

## Required environment

| Variable | Required | Default / Notes |
|---|---|---|
| `KEYCLOAK_ADMIN_PASSWORD` | Yes | e.g. `Kc@dmin!2024#Secure` |
| `KEYCLOAK_DB_PASSWORD` | Yes | e.g. `Pg#Kc2024!dbPass` (min 8 chars) |
| `AWS_REGION` | No | `eu-central-1` |
| `ENVIRONMENT` | No | `dev` |
| `NAME_PREFIX` | No | `keycloak-identity-demo` |
| `KEYCLOAK_ADMIN_USERNAME` | No | `admin` |
| `KEYCLOAK_DB_USERNAME` | No | `keycloak` |
| `KEYCLOAK_DB_ENGINE_VERSION` | No | `16` |
| `API_AUDIENCE` | No | `api` |
| `KEYCLOAK_IMAGE_URI` | No | reuse a prebuilt Keycloak image and skip the local Docker build when set |
| `LAMBDA_MEMORY_MB` | No | optional override |
| `LAMBDA_TIMEOUT_SECONDS` | No | optional override |
| `TF_STATE_BUCKET` | Yes* | required unless using local backend.tfvars |
| `TF_STATE_LOCK_TABLE` | Yes* | required unless using local backend.tfvars |
| `TERRAFORM_BACKEND_KEY` | No | defaults to `<name_prefix>/<environment>/terraform.tfstate` |

These backend values usually come from the previous bootstrap step:

- `TF_STATE_BUCKET`
  Use the bootstrap output `state_bucket_name`
  Example: `relogiosoft-keycloak-demo-tf-state-12345`
- `TF_STATE_LOCK_TABLE`
  Use the bootstrap output `lock_table_name`
  Example: `terraform-state-lock`
- `TERRAFORM_BACKEND_KEY`
  Derive it from `NAME_PREFIX` and `ENVIRONMENT`
  With the default values in this repo, use `keycloak-identity-demo/dev/terraform.tfstate`

If you prefer local backend files:

```bash
cp infra/terraform/backend.tfvars.example infra/terraform/backend.tfvars
cp infra/terraform/terraform.tfvars.example infra/terraform/terraform.tfvars
```

## Run the deploy script

```bash
AWS_REGION=eu-central-1 \
TF_STATE_BUCKET=relogiosoft-keycloak-demo-tf-state-12345 \
TF_STATE_LOCK_TABLE=terraform-state-lock \
TERRAFORM_BACKEND_KEY=keycloak-identity-demo/dev/terraform.tfstate \
KEYCLOAK_ADMIN_PASSWORD=<strong-admin-password> \
KEYCLOAK_DB_PASSWORD=<strong-db-password> \
./scripts/deploy-dev.sh
```

AWS access in this path comes from your local AWS CLI credentials, `AWS_PROFILE`, or AWS SSO session.
If you do not have Docker locally, provide `KEYCLOAK_IMAGE_URI` so the script can skip the Keycloak image build step.

> **Note for zsh users:** wrap passwords in single quotes to avoid `!` being interpreted as history expansion, e.g. `KEYCLOAK_ADMIN_PASSWORD='My!Pass'`.

## What the script does

1. builds backend artifacts
2. initializes Terraform against the configured backend
3. applies the first phase without the HTTP API
4. builds or reuses the Keycloak image
5. forces an ECS rollout and waits for service stability
6. waits for the discovery document to respond
7. applies the final phase with the HTTP API enabled
8. writes frontend env values from Terraform outputs
9. publishes the frontend
10. prints outputs and a suggested smoke-test command

## After deploy

Run the smoke test — see [Testing Guide — Canonical smoke test](testing-guide.md#canonical-smoke-test).

## Related guides

- [Testing Guide](testing-guide.md)
- [Destroy Guide](destroy-guide.md)
