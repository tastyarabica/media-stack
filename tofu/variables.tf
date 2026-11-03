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