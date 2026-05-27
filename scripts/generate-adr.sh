#!/usr/bin/env bash
set -euo pipefail

ADR_DIR="docs/02-architecture/adr"
ADR_INDEX="${ADR_DIR}/README.md"

usage() {
  echo "Usage: $0 \"ADR title\""
  echo "Example: $0 \"Adopt shared auth gateway\""
}

if [[ $# -lt 1 ]]; then
  usage
  exit 1
fi

TITLE_RAW="$*"

slugify() {
  echo "$1" | tr '[:upper:]' '[:lower:]' \
    | sed -E 's/[^a-z0-9]+/-/g' \
    | sed -E 's/^-+|-+$//g'
}

TITLE_SLUG="$(slugify "${TITLE_RAW}")"

mkdir -p "${ADR_DIR}"

LAST_NUM="$(ls -1 "${ADR_DIR}" 2>/dev/null | grep -E '^[0-9]{4}-.*\.md$' | sed -E 's/^([0-9]{4}).*/\1/' | sort | tail -n 1 || true)"
if [[ -z "${LAST_NUM}" ]]; then
  NEXT_NUM="0001"
else
  NEXT_NUM="$(printf "%04d" "$((10#${LAST_NUM} + 1))")"
fi

FILE_NAME="${NEXT_NUM}-${TITLE_SLUG}.md"
FILE_PATH="${ADR_DIR}/${FILE_NAME}"

cat > "${FILE_PATH}" <<EOF
# ADR-${NEXT_NUM}: ${TITLE_RAW}

## Status
Proposed

## Context
<!-- What problem are we solving? -->

## Decision
<!-- What are we choosing? -->

## Consequences
<!-- What becomes easier or harder? -->
EOF

if ! grep -qF "${FILE_NAME}" "${ADR_INDEX}"; then
  printf '\n- [`%s`](%s)\n' "${FILE_NAME}" "${FILE_NAME}" >> "${ADR_INDEX}"
fi

echo "Created: ${FILE_PATH}"
