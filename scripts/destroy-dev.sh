#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TERRAFORM_DIR="${ROOT_DIR}/infra/terraform"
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
ORDERS_LAMBDA_JAR="${ROOT_DIR}/backend/orders-lambda/target/orders-lambda.jar"
ADMIN_LAMBDA_JAR="${ROOT_DIR}/backend/admin-lambda/target/admin-lambda.jar"

TEMP_TFVARS=""
TEMP_ECR_IMAGE_IDS=""

cleanup() {
  local exit_code=$?
  trap - EXIT
  if [[ -n "${TEMP_TFVARS}" && -f "${TEMP_TFVARS}" ]]; then rm -f "${TEMP_TFVARS}"; fi
  if [[ -n "${TEMP_ECR_IMAGE_IDS}" && -f "${TEMP_ECR_IMAGE_IDS}" ]]; then rm -f "${TEMP_ECR_IMAGE_IDS}"; fi
  exit "${exit_code}"
}
trap cleanup EXIT

cleanup_bucket_if_exists() {
  local bucket_name="$1"
  if [[ -z "${bucket_name}" ]]; then return; fi
  if ! aws_cli s3api head-bucket --bucket "${bucket_name}" >/dev/null 2>&1; then
    printf 'S3 bucket %s was not found, skipping cleanup.\n' "${bucket_name}"
    return
  fi
  printf 'Cleaning S3 bucket s3://%s ...\n' "${bucket_name}"
  aws_cli s3 rm "s3://${bucket_name}" --recursive >/dev/null
}

cleanup_ecr_images_if_exists() {
  local repository_name="$1"
  if [[ -z "${repository_name}" ]]; then return; fi
  if ! aws_cli ecr describe-repositories --repository-names "${repository_name}" >/dev/null 2>&1; then
    printf 'ECR repository %s was not found, skipping cleanup.\n' "${repository_name}"
    return
  fi

  local image_count
  image_count="$(aws_cli ecr list-images --repository-name "${repository_name}" --query 'length(imageIds)' --output text)"
  if [[ ! "${image_count}" =~ ^[0-9]+$ ]] || (( image_count == 0 )); then
    printf 'ECR repository %s is already empty.\n' "${repository_name}"
    return
  fi

  TEMP_ECR_IMAGE_IDS="$(mktemp "/tmp/keycloak-identity-demo.XXXXXX.ecr-image-ids.json")"
  aws_cli ecr list-images --repository-name "${repository_name}" --query 'imageIds[*]' --output json >"${TEMP_ECR_IMAGE_IDS}"
  aws_cli ecr batch-delete-image --repository-name "${repository_name}" --image-ids "file://${TEMP_ECR_IMAGE_IDS}" >/dev/null
}

force_delete_secret_if_exists() {
  local secret_name="$1"
  if ! aws_cli secretsmanager describe-secret --secret-id "${secret_name}" >/dev/null 2>&1; then
    printf 'Secrets Manager secret %s was not found, skipping cleanup.\n' "${secret_name}"
    return
  fi

  printf 'Force-deleting Secrets Manager secret %s ...\n' "${secret_name}"
  aws_cli secretsmanager delete-secret --secret-id "${secret_name}" --force-delete-without-recovery >/dev/null
}

write_tfvars_file() {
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
    printf '  "deploy_api_http": true'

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
  } >"${TEMP_TFVARS}"
}

ensure_lambda_artifacts() {
  if [[ -f "${ORDERS_LAMBDA_JAR}" && -f "${ADMIN_LAMBDA_JAR}" ]]; then
    return
  fi

  require_cmd mvn
  printf 'Lambda artifacts are missing. Rebuilding backend packages before destroy...\n'
  "${ROOT_DIR}/scripts/build-backend.sh"
}

MISSING_CMDS=()
for cmd in aws terraform; do
  require_cmd "${cmd}"
done
if (( ${#MISSING_CMDS[@]} > 0 )); then
  fail "Missing required commands: ${MISSING_CMDS[*]}"
fi

require_env KEYCLOAK_ADMIN_PASSWORD
require_env KEYCLOAK_DB_PASSWORD
validate_rds_password "KEYCLOAK_DB_PASSWORD" "${KEYCLOAK_DB_PASSWORD}"
validate_optional_integer "LAMBDA_MEMORY_MB" "${LAMBDA_MEMORY_MB}"
validate_optional_integer "LAMBDA_TIMEOUT_SECONDS" "${LAMBDA_TIMEOUT_SECONDS}"

TEMP_TFVARS="$(mktemp "/tmp/keycloak-identity-demo.XXXXXX.destroy.tfvars.json")"
write_tfvars_file

printf 'Destroying environment=%s name_prefix=%s region=%s\n' "${ENVIRONMENT}" "${NAME_PREFIX}" "${AWS_REGION}"

ensure_lambda_artifacts

terraform_init_with_backend

FRONTEND_BUCKET_NAME="$(terraform_output_optional frontend_bucket_name)"
KEYCLOAK_ECR_REPOSITORY_URL="$(terraform_output_optional keycloak_ecr_repository_url)"
KEYCLOAK_ECR_REPOSITORY_NAME=""
if [[ -n "${KEYCLOAK_ECR_REPOSITORY_URL}" ]]; then
  KEYCLOAK_ECR_REPOSITORY_NAME="${KEYCLOAK_ECR_REPOSITORY_URL#*/}"
fi

RESOURCE_PREFIX="${NAME_PREFIX}-${ENVIRONMENT}"
cleanup_bucket_if_exists "${FRONTEND_BUCKET_NAME}"
cleanup_ecr_images_if_exists "${KEYCLOAK_ECR_REPOSITORY_NAME}"
force_delete_secret_if_exists "${RESOURCE_PREFIX}-keycloak-admin-password"
force_delete_secret_if_exists "${RESOURCE_PREFIX}-keycloak-db-password"

run_terraform destroy -lock-timeout=5m -auto-approve -var-file="${TEMP_TFVARS}"

printf '\nDestroy complete.\n'
