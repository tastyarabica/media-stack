output "tailnet_urls" {
  value = { for k, _ in local.apps : k => "https://${k}.${var.tailnet_domain}" }
}

output "local_urls" {
  value = { for k, v in local.apps : k => "http://localhost:${v.port}" }
}