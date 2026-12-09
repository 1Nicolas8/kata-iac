#!/bin/bash
set -euxo pipefail

dnf install -y docker
systemctl enable --now docker

REGION="${region}"
REGISTRO="${registro}"
HOST="$${REGISTRO%%/*}"

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$HOST" || exit 0
docker pull "$REGISTRO:${etiqueta}" || exit 0
docker rm -f api || true

docker run -d --name api --restart unless-stopped -p ${puerto}:${puerto} \
  -e PUERTO="${puerto}" \
  -e AWS_REGION="$REGION" \
  -e SECRETO_BASE_DATOS_ARN="${secreto_base}" \
  -e SECRETO_LLAVE_JWT_ARN="${secreto_jwt}" \
  -e COLA_EJECUCION_URL="${cola_ejecucion}" \
  -e COLA_RESULTADOS_URL="${cola_resultados}" \
  "$REGISTRO:${etiqueta}"
