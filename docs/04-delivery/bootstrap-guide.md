# Bootstrap Guide

One-time setup required before the first AWS deployment.

Bootstrap prepares the shared AWS resources that both deploy paths use:

- S3 bucket for Terraform remote state
- DynamoDB table for Terraform state locking
- IAM role for GitHub Actions OIDC access (GitHub Actions path only)

In simpler terms:

- the S3 bucket stores Terraform's shared state
- the DynamoDB table prevents two Terraform runs from changing the same state at the same time
- the IAM role lets GitHub Actions deploy to AWS without storing long-lived AWS keys in GitHub

If you deploy from your workstation, you still need the S3 bucket and DynamoDB table.
The GitHub OIDC role is only needed for the GitHub Actions path.

## When you need this step

Run bootstrap if:

- this is the first time you deploy the project into AWS
- you want to use GitHub Actions for deploys
- you want to run `./scripts/deploy-dev.sh` locally against AWS

You do not need bootstrap only for reading the code or using local troubleshooting assets in `infra/local/`.

## Before you start

### Fork the repository

Fork this repository to your GitHub account or organization before running bootstrap.
The `github_org` and `github_repo` variables must match your fork — not the original `RelogioSoft` repository — or the GitHub Actions OIDC trust will not match your workflow runs.

### AWS account and credentials

You need an AWS account with credentials that have permissions to create S3 buckets, DynamoDB tables, IAM roles, and OIDC providers. For a demo environment, AdministratorAccess is sufficient.

Check that the required tools are installed:

```bash
terraform --version
aws --version
git --version
```

Check that your AWS credentials are active:

```bash
aws sts get-caller-identity
```

### Choose these values up front

- AWS region
  Example: `eu-central-1`
- GitHub organization or user that owns the forked repository
  Example: if the repo is `YourOrg/keycloak-identity-authorization-demo`, the owner is `YourOrg`
- GitHub repository name
  Example: `keycloak-identity-authorization-demo`
- unique S3 bucket name for Terraform state
  Example: `yourorg-keycloak-demo-tf-state-12345`

## Run bootstrap

This runs three steps:

1. `terraform init` — downloads the AWS provider and initializes local bootstrap state
2. `terraform apply` — creates the S3 bucket, DynamoDB table, and GitHub Actions IAM role in AWS
3. `terraform output` — prints the values you will need in the next step

```bash
cd infra/terraform/bootstrap
terraform init
terraform apply \
  -var="github_org=<YourGitHubOrg>" \
  -var="github_repo=<YourGitHubRepo>" \
  -var="state_bucket_name=<unique-bucket-name>" \
  -var="lock_table_name=<unique-lock-table-name>"
terraform output
cd ../../..
```

`state_bucket_name` has no default and must be globally unique across all AWS accounts — S3 bucket names are a global namespace. Use a name that includes your org or project to avoid collisions, for example `yourorg-keycloak-demo-tf-state-12345`.

`lock_table_name` defaults to `terraform-state-lock`. If you have multiple projects in the same AWS account, set a unique name to avoid conflicts.

## Save these outputs

Copy the three values printed by `terraform output` — you will need them in the next step.

| Output | What it is |
|---|---|
| `state_bucket_name` | S3 bucket for Terraform remote state |
| `lock_table_name` | DynamoDB table for Terraform state locking |
| `github_actions_role_arn` | IAM role ARN for GitHub Actions OIDC |

Where to use them next:

- **GitHub Actions path** — see [GitHub Actions Guide — GitHub Environment contract](github-actions-guide.md#github-environment-contract) for how to add these as GitHub secrets
- **Local deploy path** — see [Deploy Locally — Required environment](deploy-locally.md#required-environment) for how to set these as environment variables

## Destroy bootstrap

Run this only after the main runtime stack has already been destroyed.

```bash
./scripts/destroy-bootstrap.sh \
  -var="github_org=<YourGitHubOrg>" \
  -var="github_repo=<YourGitHubRepo>" \
  -var="state_bucket_name=<unique-bucket-name>" \
  -var="lock_table_name=<unique-lock-table-name>"
```

Safety warnings:

- This removes the shared Terraform state bucket and lock table used by the main stack.
- This also removes the GitHub Actions OIDC role and the GitHub OIDC provider created by bootstrap.
- Do not run it if any repository or workflow in the same AWS account still depends on `token.actions.githubusercontent.com`.
- After bootstrap destroy, GitHub Actions deploys and destroys will stop working until bootstrap is created again.

If you omit `github_repo`, Terraform uses the default repository name `keycloak-identity-authorization-demo`.
If you deploy from a fork or a renamed repository, set `github_repo` explicitly or GitHub OIDC trust will not match your workflow runs.

