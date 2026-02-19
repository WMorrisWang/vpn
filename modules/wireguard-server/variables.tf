variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
}

variable "zone" {
  description = "GCP zone"
  type        = string
}

variable "machine_type" {
  description = "GCE machine type"
  type        = string
  default     = "e2-micro"
}

variable "name_prefix" {
  description = "Prefix for resource names (e.g. japan, us-west)"
  type        = string
}

variable "client_count" {
  description = "Number of WireGuard client configs to generate"
  type        = number
  default     = 1
}

variable "vpn_port" {
  description = "WireGuard listening port"
  type        = number
  default     = 51820
}

variable "vpn_ipv4_cidr" {
  description = "WireGuard tunnel IPv4 CIDR (e.g. 10.10.0.0/24)"
  type        = string
}

variable "gcp_subnet_cidr" {
  description = "GCP subnet CIDR range"
  type        = string
  default     = "10.0.0.0/24"
}

variable "ssh_allowed_cidrs" {
  description = "CIDRs allowed to SSH (empty = no SSH access)"
  type        = list(string)
  default     = []
}

variable "use_spot" {
  description = "Use Spot/Preemptible VMs for cost savings"
  type        = bool
  default     = true
}

variable "porkbun_api_key" {
  description = "Porkbun API key"
  type        = string
  sensitive   = true
}

variable "porkbun_secret_key" {
  description = "Porkbun secret API key"
  type        = string
  sensitive   = true
}

variable "domain" {
  description = "Root domain (e.g. cicade.net)"
  type        = string
}

variable "dns_subdomain" {
  description = "Subdomain for this VPN server (e.g. japan.vpn → japan.vpn.cicade.net)"
  type        = string
}
