timezone       = "America/New_York"
tailnet_domain = "tail67c84d.ts.net"

storage = {
  mode      = "local"
  host_path = "/mnt/d/"
}

jellyfin_hwaccel = "nvidia"

# Later, for the UGREEN NAS:
# storage = {
#   mode       = "nfs"
#   nfs_server = "192.168.1.50"
#   nfs_export = "/volume1/data"
# }