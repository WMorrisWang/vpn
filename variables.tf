variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "regions" {
  description = "Map of region configs to deploy VPN servers"
  type = map(object({
    region       = string
    zone         = string
    machine_type = string
    enabled      = bool
  }))
  default = {
    japan = {
      region       = "asia-northeast1"
      zone         = "asia-northeast1-a"
      machine_type = "e2-micro"
      enabled      = true
    }
  }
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

variable "domain" {
  description = "Root domain for VPN DNS records"
  type        = string
  default     = "cicade.net"
}
