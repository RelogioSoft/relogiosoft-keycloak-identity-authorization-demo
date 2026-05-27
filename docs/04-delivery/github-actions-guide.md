# GitHub Actions Guide

Reference for all repository workflows, how to trigger them, and the GitHub Environment contract they expect.

For a button-push walkthrough with no CLI required, see [Non-Technical Deployment Guide](non-technical-deployment-guide.md).

---

## Workflow overview

| Workflow | Trigger | Purpose |
|---|---|---|
| `ci.yml` | Push to `main`/`develop`, PR to `main` | Repo validation — docs, OpenAPI, backend tests, frontend build, Terraform |
| `tf-plan.yml` | PR touching `infra/terraform/**` | Terraform plan posted as PR comment |
| `keycloak-plan.yml` | PR touching `infra/terraform/modules/keycloak-ecs/**` or `infra/keycloak/**` | Keycloak module plan posted as PR comment |
| `deploy.yml` | Manual dispatch | Full environment deployment via OIDC |
| `destroy.yml` | Manual dispatch | Full environment teardown via OIDC |
| `docker-build-push.yml` | Manual dispatch | Build and push Keycloak custom image to ECR |
| `keycloak-apply.yml` | Manual dispatch | Apply or destroy the Keycloak module only |

All AWS access uses GitHub Actions OIDC. No long-lived AWS credentials are stored in the repository.

---

## GitHub Environment contract

Each workflow that calls AWS runs against a named GitHub Environment (`dev`). That environment must have the following secrets and variables configured.

Complete the [Bootstrap Guide](bootstrap-guide.md) first — it creates the AWS resources and prints the values you need here.

### How to set secrets and variables in GitHub

1. Go to your forked repository on GitHub
2. Click **Settings** → **Environments** → **New environment** → name it `dev`
3. Inside the `dev` environment, click **Add secret** to add each secret
4. For variables, click **Add variable** to add each variable

### Secrets

| Name | Where it comes from |
|---|---|
| `AWS_OIDC_ROLE_ARN` | `github_actions_role_arn` — bootstrap `terraform output` |
| `TF_STATE_BUCKET` | `state_bucket_name` — bootstrap `terraform output` |
| `TF_STATE_LOCK_TABLE` | `lock_table_name` — bootstrap `terraform output` |
| `KEYCLOAK_ADMIN_PASSWORD` | choose a strong password, e.g. `Kc@dmin!2024#Secure` |
| `KEYCLOAK_DB_PASSWORD` | choose a strong password (min 8 chars), e.g. `Pg#Kc2024!dbPass` |

### Variables

| Name | Example | Description |
|---|---|---|
| `AWS_REGION` | `eu-central-1` | AWS region for all resources |
| `NAME_PREFIX` | `keycloak-identity-demo` | Prefix shared across AWS resource names |
| `KEYCLOAK_ADMIN_USERNAME` | `admin` | Keycloak admin username |
| `KEYCLOAK_DB_USERNAME` | `keycloak` | RDS PostgreSQL username |
| `KEYCLOAK_DB_ENGINE_VERSION` | `16` | RDS PostgreSQL major version |
| `API_AUDIENCE` | `api` | Audience claim validated by API Gateway |

Optional:

| Name | When to use it |
|---|---|
| `KEYCLOAK_IMAGE_URI` | Reuse a prebuilt ECR image instead of building one during deploy |

---

## Workflow details

### Automatic workflows

#### `ci.yml`

**Triggered automatically** on every push to `main`/`develop` and on all PRs to `main`. No AWS access required.

Steps:
1. Markdown link check across all docs
2. OpenAPI lint via Spectral
3. Backend tests (`mvn test`)
4. Frontend build (`npm ci && npm run build`)
5. Terraform format check and validation

#### `tf-plan.yml`

**Triggered automatically** by PRs that touch `infra/terraform/**`, `tf-plan.yml`, or `deploy.yml`.

Steps:
1. Backend build (Lambda jars required by Terraform)
2. Terraform init with S3 backend
3. `terraform validate`
4. Phase 1 plan — `deploy_api_http=false`
5. Phase 2 plan — `deploy_api_http=true`
6. Both plans posted as a collapsible PR comment

The two-phase plan mirrors the two-phase deploy: the API Gateway JWT authorizer depends on a live Keycloak issuer, so it cannot be applied until Keycloak is running.

#### `keycloak-plan.yml`

**Triggered automatically** by PRs that touch `infra/terraform/modules/keycloak-ecs/**`, `infra/keycloak/**`, `keycloak-plan.yml`, or `keycloak-apply.yml`.

Steps:
1. Backend build
2. Terraform init
3. `terraform validate`
4. `terraform plan -target=module.keycloak_ecs`
5. Plan posted as PR comment

---

### Manual workflows

#### `deploy.yml`

Manual dispatch. Runs the full two-phase deployment.

Steps:
1. Java, Node.js, AWS OIDC, and Terraform setup
2. `./scripts/deploy-dev.sh` — builds artifacts, runs two-phase Terraform, publishes frontend
3. Terraform outputs printed in job summary: `frontend_url`, `keycloak_issuer`, `api_base_url`
4. Suggested smoke-test command printed in job summary

**To trigger:** Actions → Deploy → Run workflow → select environment `dev`.

#### `destroy.yml`

Manual dispatch. Requires typing `DESTROY` in the confirmation field.

Steps:
1. Confirmation check — exits if input is not exactly `DESTROY`
2. AWS OIDC and Terraform setup
3. `./scripts/destroy-dev.sh`

**To trigger:** Actions → Destroy → Run workflow → type `DESTROY` → select environment `dev`.

This removes all Terraform-managed resources. Bootstrap resources (S3 state bucket, DynamoDB table, OIDC role) are not removed — see [Bootstrap Guide — Destroy bootstrap](bootstrap-guide.md#destroy-bootstrap) to remove those separately.

#### `docker-build-push.yml`

Manual dispatch. Builds the Keycloak custom Docker image from `infra/keycloak/Dockerfile` and pushes it to ECR. Optionally force-updates the ECS service.

Use this when you have changed the Keycloak image or realm configuration and want to push a new image without running a full deploy.

Steps:
1. AWS OIDC login and ECR authentication
2. Create ECR repository if it does not exist
3. Build and push with `sha` and `latest` tags (BuildKit cache enabled)
4. Optional: force ECS service update and wait for stability
5. Job summary with image URI and reuse instructions

**To trigger:** Actions → Docker Build & Push → Run workflow → select environment `dev`.

#### `keycloak-apply.yml`

Manual dispatch. Applies (or destroys) only `module.keycloak_ecs` via Terraform target. Use when making Keycloak-specific infrastructure changes without running the full deploy.

Steps:
1. Backend build
2. Terraform init
3. `terraform apply -target=module.keycloak_ecs` or `terraform destroy -target=module.keycloak_ecs`
4. Job summary with `oidc_issuer` output and instructions for setting the `KEYCLOAK_ISSUER` secret

**To trigger:** Actions → Keycloak Apply → Run workflow → select environment and destroy flag.

---

## Related guides

- [Deployment Guide](deployment-guide.md)
- [Bootstrap Guide](bootstrap-guide.md)
- [Non-Technical Deployment Guide](non-technical-deployment-guide.md)
- [Testing Guide](testing-guide.md)
