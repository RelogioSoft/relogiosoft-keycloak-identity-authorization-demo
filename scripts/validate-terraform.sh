#!/usr/bin/env bash
set -euo pipefail

FIX_MODE="false"
if [[ "${1:-}" == "--fix" ]]; then
  FIX_MODE="true"
fi

run_validation() {
  local tf_dir="$1"

  echo "Terraform validation"
  echo "Directory: ${tf_dir}"
  echo "Fix mode:  ${FIX_MODE}"
  echo

  if [[ "${FIX_MODE}" == "true" ]]; then
    terraform -chdir="${tf_dir}" fmt -recursive
  else
    terraform -chdir="${tf_dir}" fmt -check -recursive
  fi

  terraform -chdir="${tf_dir}" init -backend=false -input=false
  terraform -chdir="${tf_dir}" validate
  echo
}

run_validation "infra/terraform"
run_validation "infra/terraform/bootstrap"

echo "OK: Terraform validation passed."
