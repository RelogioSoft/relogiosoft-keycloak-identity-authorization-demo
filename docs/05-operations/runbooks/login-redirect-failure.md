# Runbook: Login Redirect Failure

## Symptoms

- SPA loads but login does not complete
- Browser is redirected to an unexpected callback or issuer

## Checks

- Verify frontend `VITE_OIDC_*` values
- Confirm Keycloak public URL and issuer outputs
- Confirm redirect URIs are allowed in the Keycloak client config
- Check browser console and network traces for callback errors

## Recovery

- Regenerate frontend environment values from Terraform outputs
- Rebuild and redeploy the frontend
- Confirm Keycloak realm import contains the correct redirect URIs
