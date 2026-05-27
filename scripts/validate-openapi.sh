#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLS_DIR="${ROOT_DIR}/tools/linting"
RULESET="${TOOLS_DIR}/spectral.yaml"
RULESET_DISPLAY="tools/linting/spectral.yaml"
SPECTRAL_BIN="${TOOLS_DIR}/node_modules/.bin/spectral"

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <openapi-file-or-glob>"
  echo "Example: $0 apis/keycloak-demo-api/openapi.yaml"
  exit 1
fi

TARGET="$1"

if ! command -v npm >/dev/null 2>&1; then
  echo "ERROR: npm not found. Install Node.js first."
  exit 1
fi

if [[ ! -x "${SPECTRAL_BIN}" ]]; then
  echo "Installing pinned Spectral tooling from ${TOOLS_DIR}/package.json..."
  if [[ -f "${TOOLS_DIR}/package-lock.json" ]]; then
    npm ci --prefix "${TOOLS_DIR}" --no-audit --no-fund
  else
    npm install --prefix "${TOOLS_DIR}" --no-audit --no-fund
  fi
fi

echo "Running Spectral OpenAPI lint..."
echo "Ruleset: ${RULESET_DISPLAY}"
echo "Target:  ${TARGET}"
echo

"${SPECTRAL_BIN}" lint "${TARGET}" -r "${RULESET}"

echo
echo "OK: OpenAPI lint passed."
