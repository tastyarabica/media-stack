variable "state_passphrase" {
  type      = string
  sensitive = true
}

variable "container_host" {
  type        = string
  default     = "npipe:////./pipe/podman-machine-default"
  description = "Docker-compatible API endpoint (Podman machine pipe, or ssh://user@nas later)"
}

variable "tailnet_domain" {
  type        = string
  description = "e.g. tail1234.ts.net"
}

variable "timezone" {
  type    = string
  default = "America/New_York"
}

variable "puid" {
  type    = number
  default = 1000
}

variable "pgid" {
  type    = number
  default = 1000
}

variable "tailscale_tags" {
  type    = list(string)
  default = ["tag:media"]
}

variable "publish_local_ports" {
  type        = bool
  default     = true
  description = "Also publish plain-HTTP ports on the host (e.g. Jellyfin for LAN TVs)"
}

variable "storage" {
  description = "Where /data comes from: a local path inside the Podman VM, or an NFS export"
  type = object({
    mode       = string           # "local" | "nfs"
    host_path  = optional(string) # e.g. /mnt/d/data  (path as seen INSIDE the Podman VM)
    nfs_server = optional(string)
    nfs_export = optional(string)
  })

  validation {
    condition     = contains(["local", "nfs"], var.storage.mode)
    error_message = "storage.mode must be \"local\" or \"nfs\"."
  }
}

variable "media_subnet" {
  type    = string
  default = "10.89.50.0/24" # must not overlap your LAN or other Podman networks
}

variable "vm_interface" {
  type    = string
  default = "eth0"
}

variable "vm_mtu" {
  type    = number
  default = 1360
}

variable "jellyfin_hwaccel" {
  type        = string
  default     = "none"
  description = "none | nvidia (WSL2) | d3d12 (WSL2, experimental) | intel (native Linux, e.g. the UGREEN NAS)"

  validation {
    condition     = contains(["none", "nvidia", "d3d12", "intel"], var.jellyfin_hwaccel)
    error_message = "jellyfin_hwaccel must be none, nvidia, d3d12 or intel."
  }
}

variable "d3d12_devices" {
  type        = list(string)
  default     = ["/dev/dxg", "/dev/dri/card0", "/dev/dri/renderD128"]
  description = "Only list devices that exist: podman machine ssh ls -l /dev/dxg /dev/dri"
}

variable "manage_machine" {
  type        = bool
  default     = true
  description = "Run scripts/machine-setup.ps1 against the Podman machine (Windows only)"
}

variable "machine_setup_rev" {
  type        = number
  default     = 1
  description = "Bump to force machine-setup to re-run (e.g. after recreating the Podman machine)"
}