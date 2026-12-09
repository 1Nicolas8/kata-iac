data "aws_ssm_parameter" "ami_amazon_linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  metadatos = {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }
}

resource "aws_instance" "api" {
  ami                    = data.aws_ssm_parameter.ami_amazon_linux.value
  instance_type          = var.tipo_instancia
  subnet_id              = aws_subnet.publica[0].id
  vpc_security_group_ids = [aws_security_group.api.id]
  iam_instance_profile   = aws_iam_instance_profile.api.name

  user_data = templatefile("${path.module}/arranque/api.sh", {
    region          = "us-east-1"
    registro        = aws_ecr_repository.api.repository_url
    etiqueta        = var.etiqueta_imagen
    puerto          = var.puerto_api
    secreto_base    = aws_db_instance.principal.master_user_secret[0].secret_arn
    secreto_jwt     = aws_secretsmanager_secret.llave_jwt.arn
    cola_ejecucion  = aws_sqs_queue.ejecucion.url
    cola_resultados = aws_sqs_queue.resultados.url
  })

  metadata_options {
    http_endpoint               = local.metadatos.http_endpoint
    http_tokens                 = local.metadatos.http_tokens
    http_put_response_hop_limit = local.metadatos.http_put_response_hop_limit
  }

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Nombre = "${var.prefijo}-api"
  }
}

resource "aws_eip" "api" {
  domain   = "vpc"
  instance = aws_instance.api.id

  tags = {
    Nombre = "${var.prefijo}-api"
  }
}

resource "aws_cloudwatch_metric_alarm" "recuperar_api" {
  alarm_name          = "${var.prefijo}-recuperar-api"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  metric_name         = "StatusCheckFailed_System"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1
  alarm_description   = "Recupera la instancia de la API si falla el sistema."

  dimensions = {
    InstanceId = aws_instance.api.id
  }

  alarm_actions = ["arn:aws:automate:us-east-1:ec2:recover"]
}

resource "aws_launch_template" "worker" {
  name_prefix   = "${var.prefijo}-worker-"
  image_id      = data.aws_ssm_parameter.ami_amazon_linux.value
  instance_type = var.tipo_instancia

  iam_instance_profile {
    name = aws_iam_instance_profile.worker.name
  }

  vpc_security_group_ids = [aws_security_group.workers.id]

  user_data = base64encode(templatefile("${path.module}/arranque/worker.sh", {
    region          = "us-east-1"
    registro        = aws_ecr_repository.worker.repository_url
    etiqueta        = var.etiqueta_imagen
    cola_ejecucion  = aws_sqs_queue.ejecucion.url
    cola_resultados = aws_sqs_queue.resultados.url
  }))

  metadata_options {
    http_endpoint               = local.metadatos.http_endpoint
    http_tokens                 = local.metadatos.http_tokens
    http_put_response_hop_limit = local.metadatos.http_put_response_hop_limit
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size = 40
      volume_type = "gp3"
      encrypted   = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Nombre = "${var.prefijo}-worker"
    }
  }
}

resource "aws_autoscaling_group" "workers" {
  name                = "${var.prefijo}-workers"
  min_size            = 0
  max_size            = var.workers_maximo
  desired_capacity    = 0
  vpc_zone_identifier = aws_subnet.publica[*].id
  health_check_type   = "EC2"

  launch_template {
    id      = aws_launch_template.worker.id
    version = "$Latest"
  }

  tag {
    key                 = "Nombre"
    value               = "${var.prefijo}-worker"
    propagate_at_launch = true
  }
}

resource "aws_autoscaling_policy" "ampliar_workers" {
  name                   = "${var.prefijo}-workers-ampliar"
  autoscaling_group_name = aws_autoscaling_group.workers.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = 1
  cooldown               = 180
}

resource "aws_autoscaling_policy" "reducir_workers" {
  name                   = "${var.prefijo}-workers-reducir"
  autoscaling_group_name = aws_autoscaling_group.workers.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = -1
  cooldown               = 300
}

resource "aws_cloudwatch_metric_alarm" "cola_con_mensajes" {
  alarm_name          = "${var.prefijo}-cola-ejecucion-con-mensajes"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1

  dimensions = {
    QueueName = aws_sqs_queue.ejecucion.name
  }

  alarm_actions = [aws_autoscaling_policy.ampliar_workers.arn]
}

resource "aws_cloudwatch_metric_alarm" "cola_vacia" {
  alarm_name          = "${var.prefijo}-cola-ejecucion-vacia"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 10
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1

  dimensions = {
    QueueName = aws_sqs_queue.ejecucion.name
  }

  alarm_actions = [aws_autoscaling_policy.reducir_workers.arn]
}
