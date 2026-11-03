data "sops_file" "secrets" {
  source_file = "${path.module}/../secrets.sops.yaml"
}

resource "docker_network" "media" {
  name = "media-v2" # new name so containers move over cleanly

  ipam_config {
    subnet  = var.media_subnet
    gateway = cidrhost(var.media_subnet, 1)
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "docker_image" "tailscale" {
  name         = "docker.io/tailscale/tailscale:latest"
  keep_locally = true
}

# Only used once the media lives on the UGREEN NAS
resource "docker_volume" "data_nfs" {
  count  = var.storage.mode == "nfs" ? 1 : 0
  name   = "media-data-nfs"
  driver = "local"
  driver_opts = {
    type   = "nfs"
    o      = "addr=${var.storage.nfs_server},rw,nfsvers=4.1"
    device = ":${var.storage.nfs_export}"
  }
}

locals {
  data_mount = var.storage.mode == "nfs" ? {
    volume_name = docker_volume.data_nfs[0].name
    host_path   = null
  } : {
    volume_name = null
    host_path   = var.storage.host_path
  }
}