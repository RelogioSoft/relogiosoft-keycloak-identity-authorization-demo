#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TERRAFORM_DIR="${ROOT_DIR}/infra/terraform"
FRONTEND_ENV_FILE="${ROOT_DIR}/frontend/.env.production.local"
source "${ROOT_DIR}/scripts/lib/aws-common.sh"

ENVIRONMENT="${ENVIRONMENT:-dev}"
NAME_PREFIX="${NAME_PREFIX:-keycloak-identity-demo}"
AWS_REGION="${AWS_REGION:-eu-central-1}"
KEYCLOAK_ADMIN_USERNAME="${KEYCLOAK_ADMIN_USERNAME:-admin}"
KEYCLOAK_DB_USERNAME="${KEYCLOAK_DB_USERNAME:-keycloak}"
KEYCLOAK_DB_ENGINE_VERSION="${KEYCLOAK_DB_ENGINE_VERSION:-16}"
API_AUDIENCE="${API_AUDIENCE:-api}"
KEYCLOAK_IMAGE_URI="${KEYCLOAK_IMAGE_URI:-}"
LAMBDA_MEMORY_MB="${LAMBDA_MEMORY_MB:-}"
LAMBDA_TIMEOUT_SECONDS="${LAMBDA_TIMEOUT_SECONDS:-}"

TEMP_TFVARS=""
TEMP_TFVARS_FINAL=""
TEMP_TFPLAN=""
TEMP_TFPLAN_FINAL=""
CREATED_FRONTEND_ENV=0

cleanup() {
  local exit_code=$?
  trap - EXIT

  if [[ -n "${TEMP_TFVARS}" && -f "${TEMP_TFVARS}" ]]; then rm -f "${TEMP_TFVARS}"; fi
  if [[ -n "${TEMP_TFVARS_FINAL}" && -f "${TEMP_TFVARS_FINAL}" ]]; then rm -f "${TEMP_TFVARS_FINAL}"; fi
  if [[ -n "${TEMP_TFPLAN}" && -f "${TEMP_TFPLAN}" ]]; then rm -f "${TEMP_TFPLAN}"; fi
  if [[ -n "${TEMP_TFPLAN_FINAL}" && -f "${TEMP_TFPLAN_FINAL}" ]]; then rm -f "${TEMP_TFPLAN_FINAL}"; fi
  if [[ "${CREATED_FRONTEND_ENV}" == "1" && -f "${FRONTEND_ENV_FILE}" ]]; then rm -f "${FRONTEND_ENV_FILE}"; fi

  exit "${exit_code}"
}
trap cleanup EXIT

write_tfvars_file() {
  local output_file="$1"
  local deploy_api_http="$2"

  {
    printf '{\n'
    printf '  "aws_region": "%s",\n' "$(json_escape "${AWS_REGION}")"
    printf '  "environment": "%s",\n' "$(json_escape "${ENVIRONMENT}")"
    printf '  "name_prefix": "%s",\n' "$(json_escape "${NAME_PREFIX}")"
    printf '  "keycloak_admin_username": "%s",\n' "$(json_escape "${KEYCLOAK_ADMIN_USERNAME}")"
    printf '  "keycloak_admin_password": "%s",\n' "$(json_escape "${KEYCLOAK_ADMIN_PASSWORD}")"
    printf '  "keycloak_db_username": "%s",\n' "$(json_escape "${KEYCLOAK_DB_USERNAME}")"
    printf '  "keycloak_db_password": "%s",\n' "$(json_escape "${KEYCLOAK_DB_PASSWORD}")"
    printf '  "keycloak_db_engine_version": "%s",\n' "$(json_escape "${KEYCLOAK_DB_ENGINE_VERSION}")"
    printf '  "api_audience": "%s",\n' "$(json_escape "${API_AUDIENCE}")"
    printf '  "deploy_api_http": %s' "${deploy_api_http}"

    if [[ -n "${KEYCLOAK_IMAGE_URI}" ]]; then
      printf ',\n  "keycloak_image_uri": "%s"' "$(json_escape "${KEYCLOAK_IMAGE_URI}")"
    fi

    if [[ -n "${LAMBDA_MEMORY_MB}" ]]; then
      printf ',\n  "lambda_memory_mb": %s' "${LAMBDA_MEMORY_MB}"
    fi

    if [[ -n "${LAMBDA_TIMEOUT_SECONDS}" ]]; then
      printf ',\n  "lambda_timeout_seconds": %s' "${LAMBDA_TIMEOUT_SECONDS}"
    fi

    printf '\n}\n'
  } >"${output_file}"
}

MISSING_CMDS=()
for cmd in aws terraform mvn npm curl; do
  require_cmd "${cmd}"
done
if [[ -z "${KEYCLOAK_IMAGE_URI}" ]]; then
  require_cmd docker
fi
if (( ${#MISSING_CMDS[@]} > 0 )); then
  fail "Missing required commands: ${MISSING_CMDS[*]}"
fi

for path in \
  "${ROOT_DIR}/backend/pom.xml" \
  "${ROOT_DIR}/infra/terraform/main.tf" \
  "${ROOT_DIR}/infra/keycloak/Dockerfile" \
  "${ROOT_DIR}/frontend/package.json"
do
  [[ -f "${path}" ]] || fail "Required project file is missing: ${path}"
done

require_env KEYCLOAK_ADMIN_PASSWORD
require_env KEYCLOAK_DB_PASSWORD
ensure_single_line "KEYCLOAK_ADMIN_PASSWORD" "${KEYCLOAK_ADMIN_PASSWORD}"
ensure_single_line "KEYCLOAK_DB_PASSWORD" "${KEYCLOAK_DB_PASSWORD}"
validate_rds_password "KEYCLOAK_DB_PASSWORD" "${KEYCLOAK_DB_PASSWORD}"
validate_optional_integer "LAMBDA_MEMORY_MB" "${LAMBDA_MEMORY_MB}"
validate_optional_integer "LAMBDA_TIMEOUT_SECONDS" "${LAMBDA_TIMEOUT_SECONDS}"

if [[ -e "${FRONTEND_ENV_FILE}" ]]; then
  fail "${FRONTEND_ENV_FILE} already exists. Remove or rename it before running this script."
fi

printf 'Deploying environment=%s name_prefix=%s region=%s\n' "${ENVIRONMENT}" "${NAME_PREFIX}" "${AWS_REGION}"

"${ROOT_DIR}/scripts/build-backend.sh"

printf '\nRunning terraform init...\n'
terraform_init_with_backend

TEMP_TFVARS="$(mktemp "/tmp/keycloak-identity-demo.XXXXXX.tfvars.json")"
TEMP_TFPLAN="$(mktemp "/tmp/keycloak-identity-demo.XXXXXX.tfplan")"
TEMP_TFVARS_FINAL="$(mktemp "/tmp/keycloak-identity-demo.XXXXXX.final.tfvars.json")"
TEMP_TFPLAN_FINAL="$(mktemp "/tmp/keycloak-identity-demo.XXXXXX.final.tfplan")"

write_tfvars_file "${TEMP_TFVARS}" "false"
write_tfvars_file "${TEMP_TFVARS_FINAL}" "true"

RESOURCE_PREFIX="${NAME_PREFIX}-${ENVIRONMENT}"
delete_secret_if_scheduled "${RESOURCE_PREFIX}-keycloak-admin-password"
delete_secret_if_scheduled "${RESOURCE_PREFIX}-keycloak-db-password"

printf '\nRunning bootstrap terraform plan/apply...\n'
run_terraform plan -var-file="${TEMP_TFVARS}" -out="${TEMP_TFPLAN}"
run_terraform apply -auto-approve "${TEMP_TFPLAN}"

FRONTEND_BUCKET_NAME="$(terraform_output_raw frontend_bucket_name)"
FRONTEND_CLOUDFRONT_DOMAIN="$(terraform_output_raw frontend_cloudfront_domain)"
FRONTEND_CLOUDFRONT_DISTRIBUTION_ID="$(terraform_output_raw frontend_cloudfront_distribution_id)"
KEYCLOAK_PUBLIC_URL="$(terraform_output_raw keycloak_public_url)"
KEYCLOAK_ECR_REPOSITORY_URL="$(terraform_output_raw keycloak_ecr_repository_url)"
KEYCLOAK_ECS_CLUSTER_NAME="$(terraform_output_raw keycloak_ecs_cluster_name)"
KEYCLOAK_ECS_SERVICE_NAME="$(terraform_output_raw keycloak_ecs_service_name)"

if [[ -z "${KEYCLOAK_IMAGE_URI}" ]]; then
  printf '\nBuilding and pushing the Keycloak image...\n'
  AWS_REGION="${AWS_REGION}" ECR_REPOSITORY_URL="${KEYCLOAK_ECR_REPOSITORY_URL}" \
    "${ROOT_DIR}/scripts/build-keycloak-image.sh"
else
  printf '\nUsing provided KEYCLOAK_IMAGE_URI, skipping local image build.\n'
fi

printf '\nForcing a fresh Keycloak ECS deployment...\n'
aws_cli ecs update-service \
  --cluster "${KEYCLOAK_ECS_CLUSTER_NAME}" \
  --service "${KEYCLOAK_ECS_SERVICE_NAME}" \
  --force-new-deployment >/dev/null

aws_cli ecs wait services-stable \
  --cluster "${KEYCLOAK_ECS_CLUSTER_NAME}" \
  --services "${KEYCLOAK_ECS_SERVICE_NAME}"

wait_for_http \
  "${KEYCLOAK_PUBLIC_URL}/realms/demo/.well-known/openid-configuration" \
  "Keycloak discovery endpoint"

printf '\nRunning final terraform plan/apply...\n'
run_terraform plan -var-file="${TEMP_TFVARS_FINAL}" -out="${TEMP_TFPLAN_FINAL}"
run_terraform apply -auto-approve "${TEMP_TFPLAN_FINAL}"

API_INVOKE_URL="$(terraform_output_raw api_invoke_url)"
OIDC_ISSUER="$(terraform_output_raw oidc_issuer)"

{
  printf 'VITE_OIDC_AUTHORITY=%s\n' "${KEYCLOAK_PUBLIC_URL}/realms/demo/protocol/openid-connect"
  printf 'VITE_OIDC_ISSUER=%s\n' "${OIDC_ISSUER}"
  printf 'VITE_OIDC_CLIENT_ID=spa-client\n'
  printf 'VITE_OIDC_SCOPE=openid orders:read orders:write\n'
  printf 'VITE_OIDC_REDIRECT_URI=https://%s\n' "${FRONTEND_CLOUDFRONT_DOMAIN}"
  printf 'VITE_OIDC_POST_LOGOUT_REDIRECT_URI=https://%s\n' "${FRONTEND_CLOUDFRONT_DOMAIN}"
  printf 'VITE_API_BASE_URL=%s\n' "${API_INVOKE_URL}"
} >"${FRONTEND_ENV_FILE}"
CREATED_FRONTEND_ENV=1

printf '\nDeploying the frontend...\n'
AWS_REGION="${AWS_REGION}" \
  FRONTEND_BUCKET_NAME="${FRONTEND_BUCKET_NAME}" \
  FRONTEND_CLOUDFRONT_DISTRIBUTION_ID="${FRONTEND_CLOUDFRONT_DISTRIBUTION_ID}" \
  "${ROOT_DIR}/scripts/deploy-frontend.sh"

wait_for_http "https://${FRONTEND_CLOUDFRONT_DOMAIN}" "Frontend URL"

printf '\nDeployment complete.\n'
printf 'Frontend URL: https://%s\n' "${FRONTEND_CLOUDFRONT_DOMAIN}"
printf 'Keycloak URL: %s\n' "${KEYCLOAK_PUBLIC_URL}"
printf 'OIDC Issuer: %s\n' "${OIDC_ISSUER}"
printf 'API Base URL: %s\n' "${API_INVOKE_URL}"
printf '\nSuggested smoke test:\n'
printf 'FRONTEND_URL=%q \\\n' "https://${FRONTEND_CLOUDFRONT_DOMAIN}"
printf 'KEYCLOAK_ISSUER=%q \\\n' "${OIDC_ISSUER}"
printf 'API_BASE_URL=%q \\\n' "${API_INVOKE_URL}"
printf './scripts/smoke/smoke-test.sh\n'
