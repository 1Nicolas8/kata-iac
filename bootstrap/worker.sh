#!/bin/bash
set -euxo pipefail

dnf install -y docker
systemctl enable --now docker

REGION="${region}"
REGISTRY="${registry}"
HOST="$${REGISTRY%%/*}"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$HOST" || exit 0
docker pull "$REGISTRY:${tag}" || exit 0
docker rm -f worker || true

docker run -d --name worker --restart unless-stopped \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -e AWS_REGION="$REGION" \
  -e COLA_EJECUCION_URL="${execution_queue}" \
  -e COLA_RESULTADOS_URL="${results_queue}" \
  "$REGISTRY:${tag}"
