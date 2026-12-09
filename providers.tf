provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = {
      Proyecto      = var.prefix
      GestionadoPor = "terraform"
    }
  }
}

provider "random" {}
