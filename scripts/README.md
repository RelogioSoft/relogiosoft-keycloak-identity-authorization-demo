# Scripts

Run scripts from the repository root.

## Index

- Smoke tests: [`smoke/smoke-test.sh`](smoke/smoke-test.sh)
- ADR generator: [`generate-adr.sh`](generate-adr.sh)
- OpenAPI validation: [`validate-openapi.sh`](validate-openapi.sh)
- Terraform validation: [`validate-terraform.sh`](validate-terraform.sh)
- Backend build: [`build-backend.sh`](build-backend.sh)
- Keycloak image build: [`build-keycloak-image.sh`](build-keycloak-image.sh)
- Frontend deploy: [`deploy-frontend.sh`](deploy-frontend.sh)
- Dev deploy: [`deploy-dev.sh`](deploy-dev.sh)
- Dev destroy: [`destroy-dev.sh`](destroy-dev.sh)
- Bootstrap destroy: [`destroy-bootstrap.sh`](destroy-bootstrap.sh)

## Quick usage

- Smoke test: `FRONTEND_URL=... KEYCLOAK_ISSUER=... API_BASE_URL=... ./scripts/smoke/smoke-test.sh`
- Lint OpenAPI: `./scripts/validate-openapi.sh "apis/keycloak-demo-api/openapi.yaml"`
- Validate Terraform: `./scripts/validate-terraform.sh`
- Build backend: `./scripts/build-backend.sh`
- Deploy dev: `KEYCLOAK_ADMIN_PASSWORD=... KEYCLOAK_DB_PASSWORD=... ./scripts/deploy-dev.sh`
- Destroy dev: `KEYCLOAK_ADMIN_PASSWORD=... KEYCLOAK_DB_PASSWORD=... ./scripts/destroy-dev.sh`
- Destroy bootstrap: `./scripts/destroy-bootstrap.sh -var="github_org=..." -var="github_repo=..." -var="state_bucket_name=..."`

`scripts/` is the canonical automation surface for this repository. The `tools/`
directory remains only as a backward-compatible wrapper layer.
