#!/usr/bin/env bash
set -euo pipefail

: "${FRONTEND_BASE_URL:?FRONTEND_BASE_URL must be set}"
: "${KEYCLOAK_PUBLIC_BASE_URL:?KEYCLOAK_PUBLIC_BASE_URL must be set}"
: "${API_AUDIENCE:?API_AUDIENCE must be set}"

export FRONTEND_BASE_URL
export KEYCLOAK_PUBLIC_BASE_URL
export API_AUDIENCE

mkdir -p /opt/keycloak/data/import

sed "s#__FRONTEND_BASE_URL__#${FRONTEND_BASE_URL}#g" /opt/keycloak/templates/realm-template.json \
  | sed "s#__KEYCLOAK_PUBLIC_BASE_URL__#${KEYCLOAK_PUBLIC_BASE_URL}#g" \
  | sed "s#__API_AUDIENCE__#${API_AUDIENCE}#g" \
  > /opt/keycloak/data/import/realm-export.json

exec /opt/keycloak/bin/kc.sh start \
  --http-enabled=true \
  --http-port=8080 \
  --import-realm
