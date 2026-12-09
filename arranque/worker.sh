#!/bin/bash
set -euxo pipefail

dnf install -y docker
systemctl enable --now docker

REGION="${region}"
REGISTRO="${registro}"
HOST="$${REGISTRO%%/*}"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$HOST" || exit 0
docker pull "$REGISTRO:${etiqueta}" || exit 0
docker rm -f worker || true

docker run -d --name worker --restart unless-stopped \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -e AWS_REGION="$REGION" \
  -e COLA_EJECUCION_URL="${cola_ejecucion}" \
  -e COLA_RESULTADOS_URL="${cola_resultados}" \
  "$REGISTRO:${etiqueta}"
