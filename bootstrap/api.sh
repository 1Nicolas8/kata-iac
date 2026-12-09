#!/bin/bash
set -euxo pipefail

dnf install -y docker
systemctl enable --now docker

REGION="${region}"
REGISTRY="${registry}"
HOST="$${REGISTRY%%/*}"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$HOST" || exit 0
docker pull "$REGISTRY:${tag}" || exit 0
docker rm -f api || true

docker run -d --name api --restart unless-stopped -p ${port}:${port} \
  -e PUERTO="${port}" \
  -e AWS_REGION="$REGION" \
  -e SECRETO_BASE_DATOS_ARN="${db_secret}" \
  -e SECRETO_LLAVE_JWT_ARN="${jwt_secret}" \
  -e COLA_EJECUCION_URL="${execution_queue}" \
  -e COLA_RESULTADOS_URL="${results_queue}" \
  "$REGISTRY:${tag}"
