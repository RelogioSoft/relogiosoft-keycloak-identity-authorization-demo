#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf 'tools/build-keycloak-image.sh is a compatibility wrapper. Prefer ./scripts/build-keycloak-image.sh.\n' >&2
exec "${ROOT_DIR}/scripts/build-keycloak-image.sh" "$@"
