# Deployment Guide

Use this page to choose the right deployment path.

## Start in this order

1. [Bootstrap Guide](bootstrap-guide.md) — one-time AWS setup, required for both paths
2. Choose your deploy path:
   - **Recommended:** [GitHub Actions Guide](github-actions-guide.md) — standard deploy for a shared `dev` environment
   - **Alternative:** [Deploy Locally](deploy-locally.md) — manual deploy from a workstation
3. [Testing Guide](testing-guide.md) — verify the environment with the smoke test

When you are done with the environment, see [Destroy Guide](destroy-guide.md).

## Notes

- The main runtime deploy is intentionally two-phase because the API Gateway JWT authorizer depends on live Keycloak discovery.
- `KEYCLOAK_IMAGE_URI` can be used in either deploy path to reuse a prebuilt Keycloak image.
- Workflow internals live in the [GitHub Actions Guide](github-actions-guide.md).
- Workstation tools and local fallback assets are documented in [Deploy Locally](deploy-locally.md).
