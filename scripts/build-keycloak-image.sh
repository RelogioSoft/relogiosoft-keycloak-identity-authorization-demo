#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE_TAG="${IMAGE_TAG:-latest}"
DOCKER_PLATFORM="${DOCKER_PLATFORM:-linux/amd64}"
AWS_REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-eu-central-1}}"

if [[ -z "${ECR_REPOSITORY_URL:-}" ]]; then
  echo "ECR_REPOSITORY_URL is required."
  exit 1
fi

IMAGE_URI="${ECR_REPOSITORY_URL}:${IMAGE_TAG}"

aws ecr get-login-password --region "${AWS_REGION}" \
  | docker login --username AWS --password-stdin "${ECR_REPOSITORY_URL%/*}"

echo "Building Keycloak image for platform ${DOCKER_PLATFORM}"
docker build --platform "${DOCKER_PLATFORM}" -t "${IMAGE_URI}" "${ROOT_DIR}/infra/keycloak"
docker push "${IMAGE_URI}"

echo "Pushed Keycloak image ${IMAGE_URI}"
