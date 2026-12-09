resource "random_password" "jwt_key" {
  length  = 48
  special = false
}

resource "aws_secretsmanager_secret" "jwt_key" {
  name        = "${var.prefix}/llave-jwt"
  description = "Llave con la que la API firma los tokens de sesion."
}

resource "aws_secretsmanager_secret_version" "jwt_key" {
  secret_id     = aws_secretsmanager_secret.jwt_key.id
  secret_string = random_password.jwt_key.result
}
