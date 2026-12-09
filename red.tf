data "aws_availability_zones" "disponibles" {
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

data "aws_ec2_managed_prefix_list" "cloudfront" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

resource "aws_vpc" "principal" {
  cidr_block           = var.cidr_vpc
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Nombre = "${var.prefijo}-red"
  }
}

resource "aws_internet_gateway" "salida" {
  vpc_id = aws_vpc.principal.id

  tags = {
    Nombre = "${var.prefijo}-salida"
  }
}

resource "aws_subnet" "publica" {
  count = 2

  vpc_id                  = aws_vpc.principal.id
  cidr_block              = cidrsubnet(var.cidr_vpc, 8, count.index + 1)
  availability_zone       = data.aws_availability_zones.disponibles.names[count.index]
  map_public_ip_on_launch = true

  tags = {
    Nombre = "${var.prefijo}-publica-${count.index + 1}"
  }
}

resource "aws_subnet" "privada" {
  count = 2

  vpc_id            = aws_vpc.principal.id
  cidr_block        = cidrsubnet(var.cidr_vpc, 8, count.index + 11)
  availability_zone = data.aws_availability_zones.disponibles.names[count.index]

  tags = {
    Nombre = "${var.prefijo}-privada-${count.index + 1}"
  }
}

resource "aws_route_table" "publica" {
  vpc_id = aws_vpc.principal.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.salida.id
  }

  tags = {
    Nombre = "${var.prefijo}-rutas-publicas"
  }
}

resource "aws_route_table" "privada" {
  vpc_id = aws_vpc.principal.id

  tags = {
    Nombre = "${var.prefijo}-rutas-privadas"
  }
}

resource "aws_route_table_association" "publica" {
  count = 2

  subnet_id      = aws_subnet.publica[count.index].id
  route_table_id = aws_route_table.publica.id
}

resource "aws_route_table_association" "privada" {
  count = 2

  subnet_id      = aws_subnet.privada[count.index].id
  route_table_id = aws_route_table.privada.id
}

resource "aws_security_group" "api" {
  name        = "${var.prefijo}-api"
  description = "La API solo acepta trafico de CloudFront."
  vpc_id      = aws_vpc.principal.id

  ingress {
    description     = "Peticiones de CloudFront hacia la API"
    from_port       = var.puerto_api
    to_port         = var.puerto_api
    protocol        = "tcp"
    prefix_list_ids = [data.aws_ec2_managed_prefix_list.cloudfront.id]
  }

  egress {
    description = "HTTPS hacia SQS, Secrets Manager y el registro de imagenes"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS del resolver de la VPC"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = [var.cidr_vpc]
  }

  egress {
    description = "DNS del resolver de la VPC por TCP"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = [var.cidr_vpc]
  }

  tags = {
    Nombre = "${var.prefijo}-api"
  }
}

resource "aws_security_group" "workers" {
  name        = "${var.prefijo}-workers"
  description = "Workers sin trafico entrante y con salida solo por HTTPS."
  vpc_id      = aws_vpc.principal.id

  egress {
    description = "HTTPS hacia SQS y el registro de imagenes"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "DNS del resolver de la VPC"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = [var.cidr_vpc]
  }

  egress {
    description = "DNS del resolver de la VPC por TCP"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = [var.cidr_vpc]
  }

  tags = {
    Nombre = "${var.prefijo}-workers"
  }
}

resource "aws_security_group" "base" {
  name        = "${var.prefijo}-base"
  description = "PostgreSQL solo acepta conexiones de la API."
  vpc_id      = aws_vpc.principal.id

  tags = {
    Nombre = "${var.prefijo}-base"
  }
}

resource "aws_vpc_security_group_egress_rule" "api_hacia_base" {
  security_group_id            = aws_security_group.api.id
  referenced_security_group_id = aws_security_group.base.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "PostgreSQL solo hacia la base"
}

resource "aws_vpc_security_group_ingress_rule" "base_desde_api" {
  security_group_id            = aws_security_group.base.id
  referenced_security_group_id = aws_security_group.api.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "PostgreSQL con TLS desde la API"
}
