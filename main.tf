data "google_secret_manager_secret_version" "porkbun_api_key" {
  secret  = "porkbun_api_key"
  project = var.project_id
}

data "google_secret_manager_secret_version" "porkbun_secret_key" {
  secret  = "porkbun_secret_key"
  project = var.project_id
}

module "vpn" {
  source   = "./modules/wireguard-server"
  for_each = { for k, v in var.regions : k => v if v.enabled }

  project_id   = var.project_id
  region       = each.value.region
  zone         = each.value.zone
  machine_type = each.value.machine_type
  name_prefix  = each.key
  client_count = var.client_count
  vpn_port     = var.vpn_port
  use_spot     = var.use_spot

  vpn_ipv4_cidr   = cidrsubnet("10.10.0.0/16", 8, index(keys(var.regions), each.key))
  gcp_subnet_cidr = cidrsubnet("10.0.0.0/16", 8, index(keys(var.regions), each.key))

  ssh_allowed_cidrs = var.ssh_allowed_cidrs

  porkbun_api_key    = data.google_secret_manager_secret_version.porkbun_api_key.secret_data
  porkbun_secret_key = data.google_secret_manager_secret_version.porkbun_secret_key.secret_data
  domain             = var.domain
  dns_subdomain      = "${each.key}.vpn"
}
