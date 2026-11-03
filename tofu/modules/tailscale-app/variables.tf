variable "name"               { type = string }
variable "image"              { type = string }
variable "port"               { type = number }
variable "network_name"       { type = string }
variable "tailscale_image_id" { type = string }
variable "ts_tags"            { type = list(string) }

variable "config_path" {
  type    = string
  default = "/config"
}

variable "env" {
  type    = map(string)
  default = {}
}

variable "init" {
  type    = bool
  default = false
}

variable "publish_local" {
  type    = bool
  default = true
}

variable "ts_authkey" {
  type      = string
  sensitive = true
}

variable "data_mount" {
  type = object({
    volume_name = optional(string)
    host_path   = optional(string)
  })
  default = null
}

variable "ipv4_address" {
  type    = string
  default = null
}

variable "cdi_devices" {
  type    = list(string)
  default = []
}

variable "devices" {
  type    = list(string)
  default = []
}

variable "readonly_volumes" {
  type = list(object({
    host_path      = string
    container_path = string
  }))
  default = []
}

variable "extra_env" {
  type    = map(string)
  default = {}
}