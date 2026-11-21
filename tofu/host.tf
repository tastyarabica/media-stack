data "docker_registry_image" "alpine" {
  name     = "public.ecr.aws/docker/library/alpine"
}

resource "docker_image" "alpine" {
  name         = "${replace(data.docker_registry_image.alpine.name, "/:[^:/]+$/", "")}@${data.docker_registry_image.alpine.sha256_digest}"
  pull_triggers = [data.docker_registry_image.alpine.sha256_digest]
  keep_locally = true
}

resource "docker_image" "socat" {
  name         = "${replace(data.docker_registry_image.alpine.name, "/:[^:/]+$/", "")}@${data.docker_registry_image.alpine.sha256_digest}"
  pull_triggers = [data.docker_registry_image.alpine.sha256_digest]
  keep_locally = true
}

locals {
  # Checks every 30 s, so it also fixes the MTU after sleep/resume
  mtu_script_raw = <<-EOT
    while :; do
      cur=$(cat /sys/class/net/${var.vm_interface}/mtu)
      if [ "$cur" != "${var.vm_mtu}" ]; then
        if ip link set dev ${var.vm_interface} mtu ${var.vm_mtu}; then
          echo "$(date -Iseconds) mtu $cur -> ${var.vm_mtu}"
        fi
      fi
      sleep 30
    done
  EOT

  mtu_script = replace(local.mtu_script_raw, "\r", "")

  # gateway_script stays as-is (it's built with join("\n"), so no CRLF)

  # One self-restarting listener per app: VM port -> sidecar's fixed IP
  gateway_script = join("\n", concat(
    [for k, v in local.apps :
      "while :; do socat TCP4-LISTEN:${v.port},fork,reuseaddr TCP4:${cidrhost(var.media_subnet, v.host_octet)}:${v.port}; sleep 2; done &"
    ],
    ["wait"]
  ))
}

resource "docker_container" "host_mtu" {
  name         = "host-mtu"
  image        = docker_image.alpine.image_id
  restart      = "always"
  network_mode = "host"
  entrypoint   = ["/bin/sh", "-c"]
  command      = [local.mtu_script]

  capabilities {
    add = ["NET_ADMIN"]
  }
}

resource "docker_container" "local_gateway" {
  count        = var.publish_local_ports ? 1 : 0
  name         = "local-gateway"
  image        = docker_image.socat.image_id
  restart      = "always"
  network_mode = "host"
  entrypoint   = ["/bin/sh", "-c"]
  command      = ["/bin/sh", "-c", "until apk add --no-cache socat >/dev/null; do echo 'apk failed, retrying'; sleep 5; done; ${local.gateway_script}"]
}

resource "terraform_data" "machine_setup" {
  count = var.manage_machine && var.jellyfin_hwaccel == "nvidia" ? 1 : 0

  triggers_replace = [
    filesha256("${path.module}/../scripts/machine-setup.sh"),
    var.machine_setup_rev,
  ]

  provisioner "local-exec" {
    interpreter = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File"]
    command     = "${path.module}/../scripts/machine-setup.ps1"
  }
}