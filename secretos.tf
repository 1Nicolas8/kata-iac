resource "random_password" "llave_jwt" {
  length  = 48
  special = false
}

resource "aws_secretsmanager_secret" "llave_jwt" {
  name        = "${var.prefijo}/llave-jwt"
  description = "Llave con la que la API firma los tokens de sesion."
}

resource "aws_secretsmanager_secret_version" "llave_jwt" {
  secret_id     = aws_secretsmanager_secret.llave_jwt.id
  secret_string = random_password.llave_jwt.result
}
