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
  }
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
}