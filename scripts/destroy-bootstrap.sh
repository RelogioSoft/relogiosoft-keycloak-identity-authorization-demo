#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TERRAFORM_DIR="${ROOT_DIR}/infra/terraform/bootstrap"
source "${ROOT_DIR}/scripts/lib/aws-common.sh"

AWS_REGION="${AWS_REGION:-eu-central-1}"
STATE_BUCKET_NAME="${BOOTSTRAP_STATE_BUCKET:-}"

extract_var_value() {
  local var_name="$1"
  shift

  local arg
  for arg in "$@"; do
    case "${arg}" in
      -var="${var_name}="*)
        printf '%s' "${arg#-var=\"${var_name}=}" | sed 's/"$//'
        return 0
        ;;
      -var=${var_name}=*)
        printf '%s' "${arg#-var=${var_name}=}"
        return 0
        ;;
      ${var_name}=*)
        printf '%s' "${arg#${var_name}=}"
        return 0
        ;;
    esac
  done

  return 1
}

delete_versioned_bucket_if_exists() {
  local bucket_name="$1"
  if [[ -z "${bucket_name}" ]]; then
    return
  fi

  if ! aws_cli s3api head-bucket --bucket "${bucket_name}" >/dev/null 2>&1; then
    printf 'Bootstrap S3 bucket %s was not found, skipping pre-destroy cleanup.\n' "${bucket_name}"
    return
  fi

  printf 'Cleaning versioned bootstrap bucket s3://%s before terraform destroy...\n' "${bucket_name}"

  while IFS=$'\t' read -r key version_id; do
    [[ -n "${key}" && "${key}" != "None" && -n "${version_id}" && "${version_id}" != "None" ]] || continue
    aws_cli s3api delete-object --bucket "${bucket_name}" --key "${key}" --version-id "${version_id}" >/dev/null
  done < <(
    aws_cli s3api list-object-versions \
      --bucket "${bucket_name}" \
      --query 'Versions[].[Key,VersionId]' \
      --output text 2>/dev/null || true
  )

  while IFS=$'\t' read -r key version_id; do
    [[ -n "${key}" && "${key}" != "None" && -n "${version_id}" && "${version_id}" != "None" ]] || continue
    aws_cli s3api delete-object --bucket "${bucket_name}" --key "${key}" --version-id "${version_id}" >/dev/null
  done < <(
    aws_cli s3api list-object-versions \
      --bucket "${bucket_name}" \
      --query 'DeleteMarkers[].[Key,VersionId]' \
      --output text 2>/dev/null || true
  )
}

MISSING_CMDS=()
for cmd in aws terraform sed; do
  require_cmd "${cmd}"
done
if (( ${#MISSING_CMDS[@]} > 0 )); then
  fail "Missing required commands: ${MISSING_CMDS[*]}"
fi

if [[ $# -eq 0 ]]; then
  fail "Pass the same terraform destroy arguments you would use manually, for example: -var=\"github_org=...\" -var=\"github_repo=...\" -var=\"state_bucket_name=...\""
fi

if [[ -z "${STATE_BUCKET_NAME}" ]]; then
  STATE_BUCKET_NAME="$(extract_var_value "state_bucket_name" "$@" || true)"
fi

if [[ -z "${STATE_BUCKET_NAME}" ]]; then
  fail "state_bucket_name is required either as -var=\"state_bucket_name=...\" or BOOTSTRAP_STATE_BUCKET."
fi

printf 'Initializing bootstrap Terraform in %s\n' "${TERRAFORM_DIR}"
run_terraform init

delete_versioned_bucket_if_exists "${STATE_BUCKET_NAME}"

printf 'Running bootstrap terraform destroy...\n'
run_terraform destroy "$@"
