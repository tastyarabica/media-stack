provider "docker" {
  host = var.container_host
}

provider "sops" {}