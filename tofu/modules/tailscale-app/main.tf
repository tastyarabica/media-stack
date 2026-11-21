terraform {
  required_version = ">= 1.8.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 4.6"
    }
  }
}

locals {
  cert_key = "$${TS_CERT_DOMAIN}:443"

  serve_config = {
    TCP = { "443" = { HTTPS = true } }
    Web = {
      (local.cert_key) = {
        Handlers = { "/" = { Proxy = "http://127.0.0.1:${var.port}" } }
      }
    }
    AllowFunnel = { (local.cert_key) = false }
  }
}

data "docker_registry_image" "app" {
  name     = var.image
}

resource "docker_image" "app" {
  name          = "${replace(data.docker_registry_image.app.name, "/:[^:/]+$/", "")}@${data.docker_registry_image.app.sha256_digest}"
  pull_triggers = [data.docker_registry_image.app.sha256_digest]
  keep_locally  = true
}

resource "docker_volume" "ts_state" {
  name = "ts-${var.name}-state"
  lifecycle {
    prevent_destroy = true
  }
}

resource "docker_volume" "config" {
  name = "${var.name}-config"
  lifecycle {
    prevent_destroy = true # protects app databases from `tofu destroy`
  }
}

# Tailscale sidecar: owns the network namespace, the MagicDNS name and the TLS cert
resource "docker_container" "ts" {
  name     = "ts-${var.name}"
  hostname = var.name
  image    = var.tailscale_image_id
  restart  = "always"

  env = [
    "TS_AUTHKEY=${var.ts_authkey}?ephemeral=false&preauthorized=true",
    "TS_HOSTNAME=${var.name}",
    "TS_STATE_DIR=/var/lib/tailscale",
    "TS_SERVE_CONFIG=/config/serve.json",
    "TS_USERSPACE=true",
    "TS_EXTRA_ARGS=--advertise-tags=${join(",", var.ts_tags)}",
    "TS_DEBUG_DISABLE_UDP_GSO=true",
  ]

  volumes {
    volume_name    = docker_volume.ts_state.name
    container_path = "/var/lib/tailscale"
  }

  upload {
    file    = "/config/serve.json"
    content = jsonencode(local.serve_config)
  }

  networks_advanced {
    name    = var.network_name
    aliases = [var.name] # other apps reach this one as http://<name>:<port>
    ipv4_address = var.ipv4_address
  }

  dynamic "ports" {
    for_each = var.publish_local ? [var.port] : []
    content {
      internal = ports.value
      external = ports.value
    }
  }
}

# The actual app, sharing the sidecar's network namespace
resource "docker_container" "app" {
  name         = var.name
  image        = docker_image.app.image_id
  restart      = "always"
  init         = var.init
  network_mode = "container:${docker_container.ts.id}"
  env          = [for k, v in merge(var.env, var.extra_env) : "${k}=${v}"]

  dynamic "device_requests" {
    for_each = length(var.cdi_devices) > 0 ? [1] : []
    content {
      driver     = "cdi"
      device_ids = var.cdi_devices
    }
  }
  
  volumes {
    volume_name    = docker_volume.config.name
    container_path = var.config_path
  }

  dynamic "volumes" {
    for_each = var.data_mount == null ? [] : [var.data_mount]
    content {
      volume_name    = volumes.value.volume_name
      host_path      = volumes.value.host_path
      container_path = "/data"
    }
  }

  dynamic "volumes" {
    for_each = var.readonly_volumes
    content {
      host_path      = volumes.value.host_path
      container_path = volumes.value.container_path
      read_only      = true
    }
  }

  dynamic "devices" {
    for_each = toset(var.devices)
    content {
      host_path      = devices.value
      container_path = devices.value
      permissions    = "rwm"
    }
  }
}