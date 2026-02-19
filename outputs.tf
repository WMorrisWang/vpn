output "vpn_hostnames" {
  description = "Map of region name to DNS hostname"
  value       = { for k, v in module.vpn : k => v.vpn_hostname }
}

output "client_configs" {
  description = "Client configs per region (use: terraform output -json client_configs)"
  value       = { for k, v in module.vpn : k => v.client_configs }
  sensitive   = true
}
