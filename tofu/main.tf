data "sops_file" "secrets" {
  source_file = "${path.module}/../secrets.sops.yaml"
}

resource "docker_network" "media" {
  name = "media-v2"

  ipam_config {
    subnet  = var.media_subnet
    gateway = cidrhost(var.media_subnet, 1)
  }

  lifecycle {
    # Podman reports network settings back slightly differently than we send them.
    # Ignore that drift so it never triggers a replacement.
    # To change the subnet on purpose, also change the name (e.g. media-v3).
    ignore_changes = [ipam_config, ipam_driver, ipam_options, options, labels, driver, attachable, internal, ipv6]
  }
}

data "docker_registry_image" "tailscale" {
  name     = "ghcr.io/tailscale/tailscale"
}

resource "docker_image" "tailscale" {
  name         = "${replace(data.docker_registry_image.tailscale.name, "/:[^:/]+$/", "")}@${data.docker_registry_image.tailscale.sha256_digest}"
  pull_triggers = [data.docker_registry_image.tailscale.sha256_digest]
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