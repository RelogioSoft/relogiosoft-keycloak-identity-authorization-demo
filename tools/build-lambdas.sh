#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf 'tools/build-lambdas.sh is a compatibility wrapper. Prefer ./scripts/build-backend.sh.\n' >&2
exec "${ROOT_DIR}/scripts/build-backend.sh" "$@"
