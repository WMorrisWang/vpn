output "vpn_hostname" {
  description = "DNS hostname of the WireGuard server"
  value       = "${var.dns_subdomain}.${var.domain}"
}

output "client_configs" {
  description = "WireGuard client configuration files"
  value       = local.client_configs
  sensitive   = true
}
