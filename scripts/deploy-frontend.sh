#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${ROOT_DIR}/frontend/.env.production.local"

if [[ -z "${FRONTEND_BUCKET_NAME:-}" ]]; then
  echo "FRONTEND_BUCKET_NAME is required."
  exit 1
fi

if [[ -z "${FRONTEND_CLOUDFRONT_DISTRIBUTION_ID:-}" ]]; then
  echo "FRONTEND_CLOUDFRONT_DISTRIBUTION_ID is required."
  exit 1
fi

env_value() {
  local key="$1"

  if [[ -n "${!key:-}" ]]; then
    printf '%s' "${!key}"
    return
  fi

  if [[ -f "${ENV_FILE}" ]]; then
    awk -F= -v key="${key}" '$1 == key {print substr($0, index($0, "=") + 1); exit}' "${ENV_FILE}"
    return
  fi

  printf ''
}

require_frontend_config() {
  local key="$1"
  local value
  value="$(env_value "${key}")"

  if [[ -z "${value}" ]]; then
    echo "${key} must be provided through the environment or ${ENV_FILE} before building the frontend."
    exit 1
  fi
}

for key in \
  VITE_OIDC_AUTHORITY \
  VITE_OIDC_ISSUER \
  VITE_OIDC_CLIENT_ID \
  VITE_OIDC_REDIRECT_URI \
  VITE_OIDC_POST_LOGOUT_REDIRECT_URI \
  VITE_API_BASE_URL
do
  require_frontend_config "${key}"
done

cd "${ROOT_DIR}/frontend"
npm ci
npm run build

aws s3 sync dist "s3://${FRONTEND_BUCKET_NAME}" --delete
aws cloudfront create-invalidation \
  --distribution-id "${FRONTEND_CLOUDFRONT_DISTRIBUTION_ID}" \
  --paths "/*"

echo "Deployed frontend to s3://${FRONTEND_BUCKET_NAME}"
