resource "aws_sqs_queue" "ejecucion_fallidos" {
  name                      = "${var.prefijo}-ejecucion-fallidos"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
}

resource "aws_sqs_queue" "resultados_fallidos" {
  name                      = "${var.prefijo}-resultados-fallidos"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
}

resource "aws_sqs_queue" "ejecucion" {
  name                       = "${var.prefijo}-ejecucion"
  visibility_timeout_seconds = var.tiempo_visibilidad_ejecucion
  receive_wait_time_seconds  = 20
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.ejecucion_fallidos.arn
    maxReceiveCount     = var.intentos_antes_de_fallidos
  })
}

resource "aws_sqs_queue" "resultados" {
  name                       = "${var.prefijo}-resultados"
  visibility_timeout_seconds = 60
  receive_wait_time_seconds  = 20
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.resultados_fallidos.arn
    maxReceiveCount     = var.intentos_antes_de_fallidos
  })
}
