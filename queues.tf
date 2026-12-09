resource "aws_sqs_queue" "execution_dead_letter" {
  name                      = "${var.prefix}-ejecucion-fallidos"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
}

resource "aws_sqs_queue" "results_dead_letter" {
  name                      = "${var.prefix}-resultados-fallidos"
  message_retention_seconds = 1209600
  sqs_managed_sse_enabled   = true
}

resource "aws_sqs_queue" "execution" {
  name                       = "${var.prefix}-ejecucion"
  visibility_timeout_seconds = var.execution_visibility_timeout
  receive_wait_time_seconds  = 20
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.execution_dead_letter.arn
    maxReceiveCount     = var.max_receive_count
  })
}

resource "aws_sqs_queue" "results" {
  name                       = "${var.prefix}-resultados"
  visibility_timeout_seconds = 60
  receive_wait_time_seconds  = 20
  sqs_managed_sse_enabled    = true

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.results_dead_letter.arn
    maxReceiveCount     = var.max_receive_count
  })
}
