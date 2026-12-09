data "aws_ssm_parameter" "amazon_linux_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  metadata = {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }
}

resource "aws_instance" "api" {
  ami                    = data.aws_ssm_parameter.amazon_linux_ami.value
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public[0].id
  vpc_security_group_ids = [aws_security_group.api.id]
  iam_instance_profile   = aws_iam_instance_profile.api.name

  user_data = templatefile("${path.module}/bootstrap/api.sh", {
    region          = "us-east-1"
    registry        = aws_ecr_repository.api.repository_url
    tag             = var.image_tag
    port            = var.api_port
    db_secret       = aws_db_instance.main.master_user_secret[0].secret_arn
    jwt_secret      = aws_secretsmanager_secret.jwt_key.arn
    execution_queue = aws_sqs_queue.execution.url
    results_queue   = aws_sqs_queue.results.url
  })

  metadata_options {
    http_endpoint               = local.metadata.http_endpoint
    http_tokens                 = local.metadata.http_tokens
    http_put_response_hop_limit = local.metadata.http_put_response_hop_limit
  }

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Nombre = "${var.prefix}-api"
  }
}

resource "aws_eip" "api" {
  domain   = "vpc"
  instance = aws_instance.api.id

  tags = {
    Nombre = "${var.prefix}-api"
  }
}

resource "aws_cloudwatch_metric_alarm" "recover_api" {
  alarm_name          = "${var.prefix}-recuperar-api"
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
  name_prefix   = "${var.prefix}-worker-"
  image_id      = data.aws_ssm_parameter.amazon_linux_ami.value
  instance_type = var.instance_type

  iam_instance_profile {
    name = aws_iam_instance_profile.worker.name
  }

  vpc_security_group_ids = [aws_security_group.workers.id]

  user_data = base64encode(templatefile("${path.module}/bootstrap/worker.sh", {
    region          = "us-east-1"
    registry        = aws_ecr_repository.worker.repository_url
    tag             = var.image_tag
    execution_queue = aws_sqs_queue.execution.url
    results_queue   = aws_sqs_queue.results.url
  }))

  metadata_options {
    http_endpoint               = local.metadata.http_endpoint
    http_tokens                 = local.metadata.http_tokens
    http_put_response_hop_limit = local.metadata.http_put_response_hop_limit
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
      Nombre = "${var.prefix}-worker"
    }
  }
}

resource "aws_autoscaling_group" "workers" {
  name                = "${var.prefix}-workers"
  min_size            = 0
  max_size            = var.workers_max
  desired_capacity    = 0
  vpc_zone_identifier = aws_subnet.public[*].id
  health_check_type   = "EC2"

  launch_template {
    id      = aws_launch_template.worker.id
    version = "$Latest"
  }

  tag {
    key                 = "Nombre"
    value               = "${var.prefix}-worker"
    propagate_at_launch = true
  }
}

resource "aws_autoscaling_policy" "scale_out_workers" {
  name                   = "${var.prefix}-workers-ampliar"
  autoscaling_group_name = aws_autoscaling_group.workers.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = 1
  cooldown               = 180
}

resource "aws_autoscaling_policy" "scale_in_workers" {
  name                   = "${var.prefix}-workers-reducir"
  autoscaling_group_name = aws_autoscaling_group.workers.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = -1
  cooldown               = 300
}

resource "aws_cloudwatch_metric_alarm" "queue_has_messages" {
  alarm_name          = "${var.prefix}-cola-ejecucion-con-mensajes"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1

  dimensions = {
    QueueName = aws_sqs_queue.execution.name
  }

  alarm_actions = [aws_autoscaling_policy.scale_out_workers.arn]
}

resource "aws_cloudwatch_metric_alarm" "queue_empty" {
  alarm_name          = "${var.prefix}-cola-ejecucion-vacia"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 10
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1

  dimensions = {
    QueueName = aws_sqs_queue.execution.name
  }

  alarm_actions = [aws_autoscaling_policy.scale_in_workers.arn]
}
