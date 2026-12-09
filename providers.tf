provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Proyecto      = var.prefijo
      GestionadoPor = "terraform"
    }
  }
}

provider "random" {}
