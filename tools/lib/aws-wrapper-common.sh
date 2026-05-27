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

ensure_single_line() {
  local field_name="$1"
  local value="$2"

  case "${value}" in
    *$'\n'*|*$'\r'*)
      fail "${field_name} must be a single-line value."
      ;;
  esac
}

prompt_value() {
  local var_name="$1"
  local prompt_label="$2"
  local default_value="${3:-}"
  local current_value="${!var_name:-}"
  local input_value=""

  if [[ -n "${current_value}" ]]; then
    ensure_single_line "${var_name}" "${current_value}"
    return
  fi

  if [[ -n "${default_value}" ]]; then
    printf '%s [%s]: ' "${prompt_label}" "${default_value}"
  else
    printf '%s: ' "${prompt_label}"
  fi

  read -r input_value
  if [[ -z "${input_value}" ]]; then
    input_value="${default_value}"
  fi

  if [[ -z "${input_value}" ]]; then
    fail "${prompt_label} is required."
  fi

  ensure_single_line "${var_name}" "${input_value}"
  printf -v "${var_name}" '%s' "${input_value}"
}

prompt_optional_value() {
  local var_name="$1"
  local prompt_label="$2"
  local default_value="${3:-}"
  local current_value="${!var_name:-}"
  local input_value=""

  if [[ -n "${current_value}" ]]; then
    ensure_single_line "${var_name}" "${current_value}"
    return
  fi

  if [[ -n "${default_value}" ]]; then
    printf '%s [%s]: ' "${prompt_label}" "${default_value}"
  else
    printf '%s: ' "${prompt_label}"
  fi

  read -r input_value
  if [[ -z "${input_value}" ]]; then
    input_value="${default_value}"
  fi

  ensure_single_line "${var_name}" "${input_value}"
  printf -v "${var_name}" '%s' "${input_value}"
}

prompt_secret() {
  local var_name="$1"
  local prompt_label="$2"
  local default_value="${3:-}"
  local current_value="${!var_name:-}"
  local input_value=""

  if [[ -n "${current_value}" ]]; then
    ensure_single_line "${var_name}" "${current_value}"
    return
  fi

  if [[ -n "${default_value}" ]]; then
    printf '%s [hidden default]: ' "${prompt_label}"
  else
    printf '%s: ' "${prompt_label}"
  fi

  read -r -s input_value
  printf '\n'

  if [[ -z "${input_value}" ]]; then
    input_value="${default_value}"
  fi

  if [[ -z "${input_value}" ]]; then
    fail "${prompt_label} is required."
  fi

  ensure_single_line "${var_name}" "${input_value}"
  printf -v "${var_name}" '%s' "${input_value}"
}

confirm() {
  local prompt_label="$1"
  local answer=""

  printf '%s ' "${prompt_label}"
  if ! IFS= read -r answer; then
    return 1
  fi

  answer="${answer#"${answer%%[![:space:]]*}"}"
  answer="${answer%"${answer##*[![:space:]]}"}"

  case "${answer}" in
    [Yy]|[Yy][Ee][Ss])
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

json_escape() {
  local value="$1"

  value="${value//\\/\\\\}"
  value="${value//\"/\\\"}"
  value="${value//$'\t'/\\t}"

  printf '%s' "${value}"
}

validate_rds_password() {
  local field_name="$1"
  local value="$2"

  if (( ${#value} < 8 )); then
    fail "${field_name} must be at least 8 characters (RDS requirement)."
  fi
}

aws_cli() {
  AWS_PROFILE="${AWS_PROFILE}" AWS_REGION="${AWS_REGION}" AWS_DEFAULT_REGION="${AWS_REGION}" aws "$@"
}

run_terraform() {
  AWS_PROFILE="${AWS_PROFILE}" AWS_REGION="${AWS_REGION}" AWS_DEFAULT_REGION="${AWS_REGION}" \
    terraform -chdir="${TERRAFORM_DIR}" "$@"
}
