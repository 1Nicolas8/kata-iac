output "url_publica" {
  description = "Direccion HTTPS de CloudFront. El sitio y /api salen por aqui."
  value       = "https://${aws_cloudfront_distribution.entrada.domain_name}"
}

output "bucket_frontend" {
  description = "Bucket donde se sube el build de Angular."
  value       = aws_s3_bucket.frontend.bucket
}

output "registro_api" {
  description = "Registro de la imagen de la API."
  value       = aws_ecr_repository.api.repository_url
}

output "registro_worker" {
  description = "Registro de la imagen del worker."
  value       = aws_ecr_repository.worker.repository_url
}

output "cola_ejecucion" {
  description = "URL de la cola donde la API publica cada ejecucion o envio."
  value       = aws_sqs_queue.ejecucion.url
}

output "cola_resultados" {
  description = "URL de la cola donde el worker publica el resultado."
  value       = aws_sqs_queue.resultados.url
}

output "secreto_base_datos" {
  description = "ARN del secreto que RDS rota con las credenciales de PostgreSQL. No incluye la contrasena."
  value       = aws_db_instance.principal.master_user_secret[0].secret_arn
}

output "secreto_llave_jwt" {
  description = "ARN del secreto con la llave de firma de los tokens. No incluye la llave."
  value       = aws_secretsmanager_secret.llave_jwt.arn
}

output "endpoint_base" {
  description = "Host privado de PostgreSQL. Solo la API puede conectarse, por el puerto 5432 y con TLS."
  value       = aws_db_instance.principal.address
}
