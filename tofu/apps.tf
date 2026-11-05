locals {
  lsio_env = {
    PUID = tostring(var.puid)
    PGID = tostring(var.pgid)
    TZ   = var.timezone
  }

  apps = {
    prowlarr = {
      host_octet = 11,
      image       = "lscr.io/linuxserver/prowlarr:latest"
      port        = 9696
      config_path = "/config"
      env         = tomap(local.lsio_env)
      mount_data  = false
      init        = false
    }
    sonarr = {
      host_octet = 12,
      image       = "lscr.io/linuxserver/sonarr:latest"
      port        = 8989
      config_path = "/config"
      env         = tomap(local.lsio_env)
      mount_data  = true
      init        = false
    }
    radarr = {
      host_octet = 13,
      image       = "lscr.io/linuxserver/radarr:latest"
      port        = 7878
      config_path = "/config"
      env         = tomap(local.lsio_env)
      mount_data  = true
      init        = false
    }
    sabnzbd = {
      host_octet = 14,
      image       = "lscr.io/linuxserver/sabnzbd:latest"
      port        = 8080
      config_path = "/config"
      env         = tomap(local.lsio_env)
      mount_data  = true
      init        = false
    }
    jellyfin = {
      host_octet = 15,
      image       = "lscr.io/linuxserver/jellyfin:latest"
      port        = 8096
      config_path = "/config"
      env = tomap(merge(local.lsio_env, {
        JELLYFIN_PublishedServerUrl = "https://jellyfin.${var.tailnet_domain}"
      }))
      mount_data = true
      init       = false
    }
    seerr = {
      host_octet = 16,
      image       = "ghcr.io/seerr-team/seerr:latest"
      port        = 5055
      config_path = "/app/config"
      env         = tomap({ TZ = var.timezone, LOG_LEVEL = "info" })
      mount_data  = false
      init        = true
    }
    qbird = {
      host_octet  = 17,
      image       = "docker.io/qbittorrentofficial/qbittorrent-nox:latest"
      port        = 8081
      config_path = "/config"
      mount_data  = true            # mount storage at /data, like sonarr/radarr/sabnzbd
      init        = false
      env = tomap(merge(local.lsio_env, {
        QBT_LEGAL_NOTICE    = "confirm"   # only if you've read qBittorrent's legal notice
        QBT_WEBUI_PORT      = "8081"
        QBT_TORRENTING_PORT = "24768"
        UMASK               = "002"
      }))
    }
  }
}

locals {
  hw = var.jellyfin_hwaccel

  jellyfin_cdi_devices = local.hw == "nvidia" ? ["nvidia.com/gpu=all"] : []

  jellyfin_devices = concat(
    [for d in var.d3d12_devices : d if local.hw == "d3d12"],
    [for d in ["/dev/dri"] : d if local.hw == "intel"],
  )

  jellyfin_ro_volumes = [
    for v in [{ host_path = "/usr/lib/wsl", container_path = "/usr/lib/wsl" }] : v if local.hw == "d3d12"
  ]

  jellyfin_hw_env = merge(
    { for k, v in {
        NVIDIA_VISIBLE_DEVICES     = "all"
        NVIDIA_DRIVER_CAPABILITIES = "all"
      } : k => v if local.hw == "nvidia" },
    { for k, v in {
        LIBVA_DRIVER_NAME  = "d3d12"
        LIBVA_DRIVERS_PATH = "/usr/lib/x86_64-linux-gnu/dri"
        LD_LIBRARY_PATH    = "/usr/lib/wsl/lib"
      } : k => v if local.hw == "d3d12" },
  )
}

module "app" {
  source   = "./modules/tailscale-app"
  for_each = local.apps

  name               = each.key
  image              = each.value.image
  port               = each.value.port
  config_path        = each.value.config_path
  env                = each.value.env
  init               = each.value.init
  data_mount         = each.value.mount_data ? local.data_mount : null
  network_name       = docker_network.media.name
  tailscale_image_id = docker_image.tailscale.image_id
  ts_authkey         = data.sops_file.secrets.data["tailscale_oauth_secret"]
  ts_tags            = var.tailscale_tags
  publish_local      = false
  ipv4_address       = cidrhost(var.media_subnet, each.value.host_octet)

  cdi_devices        = each.key == "jellyfin" ? local.jellyfin_cdi_devices : []
  devices            = each.key == "jellyfin" ? local.jellyfin_devices : []
  readonly_volumes   = each.key == "jellyfin" ? local.jellyfin_ro_volumes : []
  extra_env          = each.key == "jellyfin" ? local.jellyfin_hw_env : {}

  depends_on = [terraform_data.machine_setup]
}