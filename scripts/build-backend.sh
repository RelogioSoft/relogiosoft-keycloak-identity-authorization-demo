#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "${ROOT_DIR}/backend"
mvn clean package

echo "Built backend Lambda artifacts:"
echo "  - ${ROOT_DIR}/backend/orders-lambda/target/orders-lambda.jar"
echo "  - ${ROOT_DIR}/backend/admin-lambda/target/admin-lambda.jar"
