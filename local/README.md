# Entorno local con Docker Compose

> Documentación central del proyecto: **[kata-documentation](https://github.com/1Nicolas8/kata-documentation)**

Levanta la plataforma completa (base de datos, migraciones, backend, frontend y las imágenes sandbox) en tu máquina. Proyecto Compose: `kata-local`. Requiere los repos `kata-backend`, `kata-frontend`, `kata-database` y `kata-iac` como carpetas hermanas.

## Levantar

```sh
cd kata-iac/local
cp .env.example .env          # ajusta DB_PASSWORD y define LLAVE_JWT
openssl rand -hex 32          # pega el resultado en LLAVE_JWT
docker compose up -d --build
```

Variables del `.env` (la plantilla `.env.example` trae las básicas):

| Variable | Para qué |
| --- | --- |
| `DB_NAME`, `DB_USER`, `DB_PASSWORD` | Base de datos PostgreSQL del compose |
| `LLAVE_JWT` | Llave de firma de los tokens; obligatoria |
| `DOCKER_GID` | Grupo del socket de Docker (`0` en Docker Desktop) |
| `DB_PORT`, `API_PORT`, `FRONT_PORT` | Puertos publicados en `127.0.0.1` |
| `POSTHOG_HOST`, `POSTHOG_TOKEN` | Opcionales: activan la grabación de la sesión de resolución. Sin ellas la grabación queda deshabilitada |

Abre http://127.0.0.1:4200. La API y su documentación Swagger están en http://127.0.0.1:3000/api/docs. El frontend publica el puerto 8080 del contenedor y reenvía `/api/` al backend.

## Parar y resetear

```sh
docker compose down        # conserva los datos (volumen kata_datos)
docker compose down -v     # borra también los datos
```

## Crear el administrador

Las credenciales se leen del entorno de tu terminal; nunca se guardan en `.env` ni en el compose.

```sh
export ADMIN_NOMBRE="..." ADMIN_CORREO="..." ADMIN_CLAVE="..."
docker compose run --rm -e ADMIN_NOMBRE -e ADMIN_CORREO -e ADMIN_CLAVE backend node dist/scripts/createAdmin.js
```

## Puertos (solo en 127.0.0.1)

| Servicio | Variable | Por defecto |
| --- | --- | --- |
| Frontend | `FRONT_PORT` | 4200 |
| API | `API_PORT` | 3000 |
| PostgreSQL | `DB_PORT` | 5433 (no 5432, para no chocar con un Postgres local) |

Si esos puertos están ocupados, cámbialos en `.env`.

## Sandbox y acceso a Docker

El backend lanza contenedores sandbox (`kata-sandbox-<lenguaje>:1`) con el CLI de Docker y el socket `/var/run/docker.sock` del host. El proceso corre como usuario `node` (no root) y se le añade el grupo `DOCKER_GID`. Con Docker Desktop el socket pertenece al grupo `root` (GID 0, valor por defecto). En Docker Engine nativo usa el GID del grupo `docker` del host: `stat -c %g /var/run/docker.sock`.

Montar el socket equivale a dar control del motor Docker al backend: úsalo solo en local, nunca en un servidor público.
