# Non-Technical Deployment Guide

Use this guide if you want to deploy the showcase using GitHub Actions without running any commands locally. The only tools you need are a GitHub account and an AWS account with the bootstrap already completed.

> If you have not done the one-time bootstrap yet, ask your engineer to complete [Bootstrap Guide](bootstrap-guide.md) first. The bootstrap creates the S3 state bucket, DynamoDB lock table, and OIDC role that this guide depends on.

---

## Before you start

Confirm that the following are in place. Your engineer can verify these.

| Requirement | What it means |
|---|---|
| Bootstrap completed | S3 state bucket, DynamoDB table, and OIDC role exist in your AWS account |
| GitHub Actions secrets set | `AWS_OIDC_ROLE_ARN`, `TF_STATE_BUCKET`, `TF_STATE_LOCK_TABLE`, `KEYCLOAK_ADMIN_PASSWORD`, `KEYCLOAK_DB_PASSWORD` are set in the repository secrets |
| GitHub Actions variables set | `AWS_REGION`, `NAME_PREFIX` are set in the repository variables (or left to defaults) |

---

## Step 1 — Run the Deploy workflow

1. Go to the repository on GitHub.
2. Click the **Actions** tab.
3. In the left sidebar, click **Deploy**.
4. Click the **Run workflow** button on the right.
5. Leave **environment** set to `dev`.
6. Click **Run workflow**.

The workflow will:
- build the Java Lambda artifacts
- build and push the Keycloak Docker image to ECR (first run only)
- run Terraform to provision all AWS infrastructure
- deploy the React SPA to S3 and invalidate CloudFront
- print the frontend URL, Keycloak issuer, and API base URL in the job summary

The first run takes approximately 20–30 minutes because RDS PostgreSQL provisioning is slow.

---

## Step 2 — Check the job summary

1. Click into the finished **Deploy** run.
2. Scroll to the bottom of the page to see the **job summary**.
3. You will find a table with three values:

| Output | What it is |
|---|---|
| `frontend_url` | The CloudFront URL for the React SPA |
| `keycloak_issuer` | The Keycloak OIDC discovery endpoint base URL |
| `api_base_url` | The API Gateway invoke URL |

Open `frontend_url` in a browser to confirm the SPA loads and Keycloak login appears.

---

## Step 3 — Run a smoke test (optional)

The job summary also shows a ready-to-paste smoke test command. Copy it and run it from a terminal that has AWS credentials, or ask your engineer to run it.

The smoke test verifies:
- the frontend is reachable
- the Keycloak discovery endpoint responds
- the API returns the expected responses for authenticated and unauthenticated requests

---

## Rebuilding the Keycloak image (optional)

If you have made changes to `infra/keycloak/Dockerfile` or the realm configuration and want to rebuild and push the image without doing a full deploy:

1. Go to **Actions** → **Docker Build & Push**.
2. Click **Run workflow**.
3. Leave environment as `dev`.
4. Set **Force ECS service update** to `true` to restart the Keycloak container after the push.
5. Click **Run workflow**.

The job summary will show the new image URI. You can copy it and set it as the `KEYCLOAK_IMAGE_URI` variable to pin subsequent deploys to this image.

---

## Applying Keycloak infrastructure changes only (optional)

If you have changed Keycloak-specific Terraform configuration (the `keycloak-ecs` module) and want to apply only those changes without running the full deploy:

1. Go to **Actions** → **Keycloak Apply**.
2. Click **Run workflow**.
3. Leave environment as `dev` and destroy as `false`.
4. Click **Run workflow**.

---

## Destroying the environment

When you are finished and want to tear down all AWS resources:

1. Go to **Actions** → **Destroy**.
2. Click **Run workflow**.
3. In the **confirm** field, type `DESTROY` (all capitals).
4. Click **Run workflow**.

This removes all Terraform-managed AWS resources. The S3 state bucket and DynamoDB lock table from the bootstrap are **not** removed by this workflow. To remove those, ask your engineer to follow the [Bootstrap Guide — Destroy bootstrap](bootstrap-guide.md#destroy-bootstrap).

---

## Troubleshooting

| Symptom | Where to look |
|---|---|
| Deploy workflow fails at Terraform apply | Check the Actions log for the failing step. Common causes: IAM permissions on the OIDC role, missing secrets, or a first-run RDS timeout. |
| Frontend loads but login fails | Keycloak may still be starting. Wait 2–3 minutes and retry. See [Keycloak Discovery Failure runbook](../05-operations/runbooks/keycloak-discovery-failure.md). |
| API returns 401 | The JWT authorizer is checking issuer and audience. Confirm `API_AUDIENCE` variable matches the Keycloak client configuration. |
| Destroy workflow fails | ECS tasks or S3 objects may need manual cleanup. See [Destroy Guide](destroy-guide.md). |

For deeper troubleshooting, see [Troubleshooting](../05-operations/troubleshooting.md).
