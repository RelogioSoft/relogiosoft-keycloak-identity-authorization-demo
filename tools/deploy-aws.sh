#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf 'tools/deploy-aws.sh is a compatibility wrapper. Prefer ./scripts/deploy-dev.sh.\n' >&2
exec "${ROOT_DIR}/scripts/deploy-dev.sh" "$@"
