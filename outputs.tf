output "public_url" {
  description = "Direccion HTTPS de CloudFront. El sitio y /api salen por aqui."
  value       = "https://${aws_cloudfront_distribution.edge.domain_name}"
}

output "frontend_bucket" {
  description = "Bucket donde se sube el build de Angular."
  value       = aws_s3_bucket.frontend.bucket
}

output "api_registry" {
  description = "Registro de la imagen de la API."
  value       = aws_ecr_repository.api.repository_url
}

output "worker_registry" {
  description = "Registro de la imagen del worker."
  value       = aws_ecr_repository.worker.repository_url
}

output "execution_queue" {
  description = "URL de la cola donde la API publica cada ejecucion o envio."
  value       = aws_sqs_queue.execution.url
}

output "results_queue" {
  description = "URL de la cola donde el worker publica el resultado."
  value       = aws_sqs_queue.results.url
}

output "database_secret" {
  description = "ARN del secreto que RDS rota con las credenciales de PostgreSQL. No incluye la contrasena."
  value       = aws_db_instance.main.master_user_secret[0].secret_arn
}

output "jwt_key_secret" {
  description = "ARN del secreto con la llave de firma de los tokens. No incluye la llave."
  value       = aws_secretsmanager_secret.jwt_key.arn
}

output "database_endpoint" {
  description = "Host privado de PostgreSQL. Solo la API puede conectarse, por el puerto 5432 y con TLS."
  value       = aws_db_instance.main.address
}
