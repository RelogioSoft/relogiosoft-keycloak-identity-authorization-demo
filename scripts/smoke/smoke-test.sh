#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# Post-deployment smoke test for the Keycloak identity showcase.
#
# Required environment:
#   FRONTEND_URL
#   KEYCLOAK_ISSUER
#   API_BASE_URL
#
# Optional environment:
#   USER_TOKEN
#   ADMIN_TOKEN
#   KEYCLOAK_TOKEN_CLIENT_ID (default: smoke-test-cli)
#   USER_SMOKE_USERNAME      (default: user1)
#   USER_SMOKE_PASSWORD      (default: password1)
#   ADMIN_SMOKE_USERNAME     (default: admin1)
#   ADMIN_SMOKE_PASSWORD     (default: password1)
#   SMOKE_TOKEN_SCOPE        (default: openid orders:read orders:write)
#   TENANT_ID            (default: tenantA)
#   MISMATCH_TENANT_ID   (default: tenantB)
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

FRONTEND_URL="${FRONTEND_URL:?FRONTEND_URL is required}"
KEYCLOAK_ISSUER="${KEYCLOAK_ISSUER:?KEYCLOAK_ISSUER is required}"
API_BASE_URL="${API_BASE_URL:?API_BASE_URL is required}"
USER_TOKEN="${USER_TOKEN:-}"
ADMIN_TOKEN="${ADMIN_TOKEN:-}"
KEYCLOAK_TOKEN_CLIENT_ID="${KEYCLOAK_TOKEN_CLIENT_ID:-smoke-test-cli}"
USER_SMOKE_USERNAME="${USER_SMOKE_USERNAME:-user1}"
USER_SMOKE_PASSWORD="${USER_SMOKE_PASSWORD:-password1}"
ADMIN_SMOKE_USERNAME="${ADMIN_SMOKE_USERNAME:-admin1}"
ADMIN_SMOKE_PASSWORD="${ADMIN_SMOKE_PASSWORD:-password1}"
SMOKE_TOKEN_SCOPE="${SMOKE_TOKEN_SCOPE:-openid orders:read orders:write}"
TENANT_ID="${TENANT_ID:-tenantA}"
MISMATCH_TENANT_ID="${MISMATCH_TENANT_ID:-tenantB}"

for cmd in curl jq; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "ERROR: ${cmd} is required." >&2
    exit 1
  fi
done

FRONTEND_URL="${FRONTEND_URL%/}"
KEYCLOAK_ISSUER="${KEYCLOAK_ISSUER%/}"
API_BASE_URL="${API_BASE_URL%/}"
DISCOVERY_URL="${KEYCLOAK_ISSUER}/.well-known/openid-configuration"

FAILURES=0

pass() {
  echo "  OK  $*"
}

fail() {
  echo "  FAIL  $*" >&2
  FAILURES=$((FAILURES + 1))
}

check_http() {
  local label="$1"
  local expected="$2"
  local actual="$3"

  if [[ "${actual}" == "${expected}" ]]; then
    pass "${label} -> HTTP ${actual}"
  else
    fail "${label} -> expected HTTP ${expected}, got ${actual}"
  fi
}

request_code() {
  curl -sS -L -o /dev/null -w "%{http_code}" "$@"
}

fetch_access_token() {
  local username="$1"
  local password="$2"
  local token_label="$3"
  local response http_code token_endpoint access_token error_message

  token_endpoint="$(echo "${DISCOVERY_BODY}" | jq -r '.token_endpoint // empty')"
  if [[ -z "${token_endpoint}" ]]; then
    fail "${token_label} token lookup -> discovery document does not expose token_endpoint"
    return 1
  fi

  response="$(
    curl -sS -L \
      -w $'\n%{http_code}' \
      -H "Content-Type: application/x-www-form-urlencoded" \
      -d "grant_type=password" \
      --data-urlencode "client_id=${KEYCLOAK_TOKEN_CLIENT_ID}" \
      --data-urlencode "username=${username}" \
      --data-urlencode "password=${password}" \
      --data-urlencode "scope=${SMOKE_TOKEN_SCOPE}" \
      "${token_endpoint}"
  )"
  http_code="$(echo "${response}" | tail -n 1)"
  response="$(echo "${response}" | sed '$d')"

  if [[ "${http_code}" != "200" ]]; then
    error_message="$(echo "${response}" | jq -r '.error_description // .error // "token request failed"' 2>/dev/null || echo "token request failed")"
    fail "${token_label} token lookup -> HTTP ${http_code} (${error_message})"
    return 1
  fi

  access_token="$(echo "${response}" | jq -r '.access_token // empty')"
  if [[ -z "${access_token}" ]]; then
    fail "${token_label} token lookup -> response did not contain access_token"
    return 1
  fi

  pass "${token_label} token acquired for ${username}" >&2
  printf '%s' "${access_token}"
}

echo
echo "Smoke test targets"
echo "  FRONTEND_URL:    ${FRONTEND_URL}"
echo "  KEYCLOAK_ISSUER: ${KEYCLOAK_ISSUER}"
echo "  API_BASE_URL:    ${API_BASE_URL}"

echo
echo "== Frontend =="
FRONTEND_CODE="$(request_code "${FRONTEND_URL}")"
check_http "Frontend URL" "200" "${FRONTEND_CODE}"

echo
echo "== Keycloak discovery =="
DISCOVERY_CODE="$(request_code "${DISCOVERY_URL}")"
check_http "OIDC discovery document" "200" "${DISCOVERY_CODE}"
if [[ "${DISCOVERY_CODE}" == "200" ]]; then
  DISCOVERY_BODY="$(curl -sS -L "${DISCOVERY_URL}")"
  DISCOVERY_ISSUER="$(echo "${DISCOVERY_BODY}" | jq -r '.issuer // "missing"')"
  if [[ "${DISCOVERY_ISSUER}" == "${KEYCLOAK_ISSUER}" ]]; then
    pass "Discovery issuer matches KEYCLOAK_ISSUER"
  else
    fail "Discovery issuer mismatch -> expected ${KEYCLOAK_ISSUER}, got ${DISCOVERY_ISSUER}"
  fi
fi

AUTO_TOKEN_FAILURES=0
if [[ "${DISCOVERY_CODE}" == "200" && ( -z "${USER_TOKEN}" || -z "${ADMIN_TOKEN}" ) ]]; then
  echo
  echo "== Automatic token lookup =="

  if [[ -z "${USER_TOKEN}" ]]; then
    if ! USER_TOKEN="$(fetch_access_token "${USER_SMOKE_USERNAME}" "${USER_SMOKE_PASSWORD}" "USER")"; then
      AUTO_TOKEN_FAILURES=$((AUTO_TOKEN_FAILURES + 1))
    fi
  fi

  if [[ -z "${ADMIN_TOKEN}" ]]; then
    if [[ "${ADMIN_SMOKE_USERNAME}" == "${USER_SMOKE_USERNAME}" && "${ADMIN_SMOKE_PASSWORD}" == "${USER_SMOKE_PASSWORD}" && -n "${USER_TOKEN}" ]]; then
      ADMIN_TOKEN="${USER_TOKEN}"
      pass "ADMIN token reuses USER token"
    elif ! ADMIN_TOKEN="$(fetch_access_token "${ADMIN_SMOKE_USERNAME}" "${ADMIN_SMOKE_PASSWORD}" "ADMIN")"; then
      AUTO_TOKEN_FAILURES=$((AUTO_TOKEN_FAILURES + 1))
    fi
  fi
fi

if [[ "${AUTO_TOKEN_FAILURES}" -ne 0 ]]; then
  FAILURES=$((FAILURES + AUTO_TOKEN_FAILURES))
  echo "  INFO  Automatic token lookup failed. You can still pass USER_TOKEN and ADMIN_TOKEN explicitly."
fi

echo
echo "== Unauthenticated API checks =="
NO_TOKEN_ORDERS="$(request_code "${API_BASE_URL}/orders")"
check_http "GET /orders without token" "401" "${NO_TOKEN_ORDERS}"

NO_TOKEN_ADMIN="$(request_code "${API_BASE_URL}/admin/health")"
check_http "GET /admin/health without token" "401" "${NO_TOKEN_ADMIN}"

echo
echo "== User token checks =="
if [[ -z "${USER_TOKEN}" ]]; then
  echo "  SKIP  USER_TOKEN not provided"
else
  USER_ORDERS="$(request_code -H "Authorization: Bearer ${USER_TOKEN}" "${API_BASE_URL}/orders")"
  check_http "GET /orders with USER_TOKEN" "200" "${USER_ORDERS}"

  USER_CREATE="$(request_code \
    -X POST \
    -H "Authorization: Bearer ${USER_TOKEN}" \
    -H "Content-Type: application/json" \
    -d '{"note":"smoke-test"}' \
    "${API_BASE_URL}/orders")"
  check_http "POST /orders with USER_TOKEN" "403" "${USER_CREATE}"

  TENANT_MATCH="$(request_code \
    -H "Authorization: Bearer ${USER_TOKEN}" \
    "${API_BASE_URL}/tenants/${TENANT_ID}/orders")"
  check_http "GET /tenants/${TENANT_ID}/orders with USER_TOKEN" "200" "${TENANT_MATCH}"

  TENANT_MISMATCH="$(request_code \
    -H "Authorization: Bearer ${USER_TOKEN}" \
    "${API_BASE_URL}/tenants/${MISMATCH_TENANT_ID}/orders")"
  check_http "GET /tenants/${MISMATCH_TENANT_ID}/orders with USER_TOKEN" "403" "${TENANT_MISMATCH}"
fi

echo
echo "== Admin token checks =="
if [[ -z "${ADMIN_TOKEN}" ]]; then
  echo "  SKIP  ADMIN_TOKEN not provided"
else
  ADMIN_HEALTH="$(request_code \
    -H "Authorization: Bearer ${ADMIN_TOKEN}" \
    "${API_BASE_URL}/admin/health")"
  check_http "GET /admin/health with ADMIN_TOKEN" "200" "${ADMIN_HEALTH}"
fi

echo
if [[ "${FAILURES}" -eq 0 ]]; then
  echo "Smoke tests passed."
else
  echo "Smoke tests failed: ${FAILURES}" >&2
  exit 1
fi
