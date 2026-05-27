#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
printf 'tools/destroy-aws.sh is a compatibility wrapper. Prefer ./scripts/destroy-dev.sh.\n' >&2
exec "${ROOT_DIR}/scripts/destroy-dev.sh" "$@"
