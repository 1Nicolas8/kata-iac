# kata-iac

> Documentación central del proyecto: **[kata-documentation](https://github.com/1Nicolas8/kata-documentation)**

Infraestructura de la Plataforma de Evaluación Técnica en AWS, en `us-east-1`. Es una propuesta de despliegue: el motor de ejecución se separa en workers que consumen colas. No modifica `kata-backend`, `kata-frontend`, `kata-database` ni `kata-documentation`.

## Estado

La infraestructura de este repositorio es una propuesta de despliegue en AWS. Está validada con `terraform fmt` y `terraform validate`, pero **no está desplegada**: no se ejecutó `terraform plan` ni `terraform apply` contra ninguna cuenta. El alcance del proyecto es el entorno local.

## Entorno local

El entorno de trabajo es [`local/`](local/README.md), con Docker Compose. Allí el backend ejecuta él mismo el código de los candidatos, en contenedores sandbox.

La arquitectura AWS de este repositorio separa la ejecución en workers que consumen colas SQS. El backend actual todavía no los usa (ver la sección de variables más abajo): es la evolución prevista, y por eso existen las dos configuraciones.

## Qué crearía `terraform apply`

`terraform apply` crearía la plataforma. No publica las imágenes, no corre las migraciones y no sube el sitio. Esas piezas siguen en sus repos.

CloudFront, en el plan Free, es la única puerta de entrada con HTTPS. El sitio de Angular está en S3 y solo CloudFront puede leerlo. `/api/*` se reenvía a una instancia EC2. No hay balanceador ni API Gateway.

El WAF limita las peticiones por IP y aplica reglas administradas. En las rutas de ejecutar y enviar código no inspecciona el cuerpo, para no bloquear un programa legítimo. El límite por IP sí aplica en esas rutas.

La instancia de la API solo acepta tráfico de CloudFront, en el puerto 3000. No tiene SSH: se administra con Session Manager. Si el sistema de la instancia falla, EC2 la recupera.

RDS PostgreSQL 18 está en subredes privadas, cifrado, con TLS obligatorio y respaldos automáticos. Solo el grupo de seguridad de la API puede conectarse. RDS guarda y rota la contraseña en Secrets Manager. Hay otro secreto, aparte, con la llave de firma de los tokens. El rol de la API puede leer los dos. El rol de los workers no puede leer ninguno.

Hay dos colas SQS: ejecución y resultados. Cada una envía a su cola de mensajes fallidos lo que no se procesa tras varios intentos. El tiempo de visibilidad de la cola de ejecución es de 300 segundos, por encima del tiempo máximo de una ejecución.

Los workers son un grupo de Auto Scaling en subredes públicas. Arranca en cero. Cuando la cola de ejecución tiene mensajes visibles, suma una instancia; si la cola sigue vacía diez minutos, la quita. No tienen reglas de entrada. La salida es solo HTTPS, hacia SQS y el registro de imágenes, más el DNS de la propia red. No hay NAT Gateway ni VPC endpoints.

El registro guarda dos imágenes: `kata-api` y `kata-worker`. Este repo no las construye. Al arrancar, cada instancia intenta descargar la suya. Si todavía no existe, la instancia queda encendida y se puede entrar por Session Manager.

## Qué tiene que leer el backend cuando se conecte

La infraestructura deja estas variables de entorno. El backend de hoy no las usa.

| Variable | Quién | Contenido |
|---|---|---|
| `SECRETO_BASE_DATOS_ARN` | API | ARN del secreto de RDS |
| `SECRETO_LLAVE_JWT_ARN` | API | ARN de la llave de los tokens |
| `COLA_EJECUCION_URL` | API y worker | Cola donde se publica el trabajo |
| `COLA_RESULTADOS_URL` | API y worker | Cola donde vuelve el resultado |
| `AWS_REGION` | API y worker | `us-east-1` |

La API publica en la cola de ejecución y consume la de resultados. El worker hace lo contrario y no entra a la base. El contenedor del worker recibe el socket de Docker para lanzar el contenedor de cada envío. Los contenedores del candidato siguen sin red; eso lo define el worker, no esta red.

## Uso

Hace falta Terraform 1.10 o superior y credenciales de la cuenta, con permiso para crear estos servicios. Desde esta carpeta:

```bash
terraform init
terraform plan -var-file=example.tfvars
```

`apply` solo cuando se quiera crear los recursos de verdad; hasta hoy no se ha hecho. `destroy` los borra. El bucket del frontend y los registros se vacían al destruir, porque este entorno es el de la kata.

El estado de Terraform guarda la llave de los tokens. No se commitea: `.gitignore` excluye `*.tfstate`.

## Orden con los otros repos

1. Esta infraestructura.
2. Las migraciones de `kata-database`, contra el host privado de RDS, desde un lugar que llegue a esa red.
3. Las imágenes de `kata-backend` en los dos registros.
4. El build de Angular en el bucket del frontend.

La dirección pública sale en el output `public_url`.
