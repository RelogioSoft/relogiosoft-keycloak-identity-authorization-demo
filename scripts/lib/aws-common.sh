#!/usr/bin/env bash

fail() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}

require_cmd() {
  local cmd="$1"
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    MISSING_CMDS+=("${cmd}")
  fi
}

require_env() {
  local var_name="$1"
  if [[ -z "${!var_name:-}" ]]; then
    fail "${var_name} is required."
  fi
}

ensure_single_line() {
  local field_name="$1"
  local value="$2"
  case "${value}" in
    *$'\n'*|*$'\r'*) fail "${field_name} must be a single-line value." ;;
  esac
}

validate_rds_password() {
  local field_name="$1"
  local value="$2"
  if (( ${#value} < 8 )); then
    fail "${field_name} must be at least 8 characters."
  fi
}

validate_optional_integer() {
  local field_name="$1"
  local value="$2"
  if [[ -n "${value}" && ! "${value}" =~ ^[0-9]+$ ]]; then
    fail "${field_name} must be an integer."
  fi
}

json_escape() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\"/\\\"}"
  value="${value//$'\t'/\\t}"
  printf '%s' "${value}"
}

aws_cli() {
  if [[ -n "${AWS_PROFILE:-}" ]]; then
    AWS_PROFILE="${AWS_PROFILE}" AWS_REGION="${AWS_REGION}" AWS_DEFAULT_REGION="${AWS_REGION}" aws "$@"
    return
  fi

  AWS_REGION="${AWS_REGION}" AWS_DEFAULT_REGION="${AWS_REGION}" aws "$@"
}

run_terraform() {
  if [[ -n "${AWS_PROFILE:-}" ]]; then
    AWS_PROFILE="${AWS_PROFILE}" AWS_REGION="${AWS_REGION}" AWS_DEFAULT_REGION="${AWS_REGION}" \
      terraform -chdir="${TERRAFORM_DIR}" "$@"
    return
  fi

  AWS_REGION="${AWS_REGION}" AWS_DEFAULT_REGION="${AWS_REGION}" \
    terraform -chdir="${TERRAFORM_DIR}" "$@"
}

terraform_init_with_backend() {
  local backend_key="${TERRAFORM_BACKEND_KEY:-${NAME_PREFIX}/${ENVIRONMENT}/terraform.tfstate}"
  if [[ -n "${TF_STATE_BUCKET:-}" && -n "${TF_STATE_LOCK_TABLE:-}" ]]; then
    run_terraform init -reconfigure \
      -backend-config="bucket=${TF_STATE_BUCKET}" \
      -backend-config="key=${backend_key}" \
      -backend-config="region=${AWS_REGION}" \
      -backend-config="dynamodb_table=${TF_STATE_LOCK_TABLE}" \
      -backend-config="encrypt=true"
    return
  fi

  if [[ -f "${TERRAFORM_DIR}/backend.tfvars" ]]; then
    run_terraform init -backend-config=backend.tfvars
    return
  fi

  run_terraform init
}

terraform_output_raw() {
  local output_name="$1"
  local output_value
  output_value="$(run_terraform output -raw "${output_name}")"
  if [[ -z "${output_value}" ]]; then
    fail "Terraform output ${output_name} is empty."
  fi
  printf '%s' "${output_value}"
}

terraform_output_optional() {
  local output_name="$1"
  run_terraform output -raw "${output_name}" 2>/dev/null || true
}

delete_secret_if_scheduled() {
  local secret_name="$1"
  local deleted_date=""

  deleted_date="$(aws_cli secretsmanager describe-secret \
    --secret-id "${secret_name}" \
    --query 'DeletedDate' \
    --output text 2>/dev/null || true)"

  if [[ -z "${deleted_date}" || "${deleted_date}" == "None" ]]; then
    return
  fi

  printf 'Force-deleting secret %s because it is scheduled for deletion.\n' "${secret_name}"
  aws_cli secretsmanager delete-secret --secret-id "${secret_name}" --force-delete-without-recovery >/dev/null
}

wait_for_http() {
  local url="$1"
  local label="$2"
  local timeout_seconds="${3:-300}"
  local sleep_seconds="${4:-10}"
  local elapsed_seconds=0

  printf 'Waiting for %s at %s\n' "${label}" "${url}"

  while true; do
    if curl --fail --silent --show-error --location "${url}" >/dev/null 2>&1; then
      printf '%s is available.\n' "${label}"
      return 0
    fi

    if (( elapsed_seconds >= timeout_seconds )); then
      fail "${label} did not become available within ${timeout_seconds} seconds."
    fi

    sleep "${sleep_seconds}"
    elapsed_seconds=$((elapsed_seconds + sleep_seconds))
  done
}
