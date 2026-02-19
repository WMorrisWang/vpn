# --- Key Generation ---

resource "wireguard_asymmetric_key" "server" {}

resource "wireguard_asymmetric_key" "clients" {
  count = var.client_count
}

# --- Networking ---

resource "google_compute_network" "vpn" {
  name                    = "${var.name_prefix}-vpn-network"
  project                 = var.project_id
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "vpn" {
  name          = "${var.name_prefix}-vpn-subnet"
  project       = var.project_id
  region        = var.region
  network       = google_compute_network.vpn.id
  ip_cidr_range = var.gcp_subnet_cidr
}

# --- Firewall Rules ---

resource "google_compute_firewall" "wireguard" {
  name    = "${var.name_prefix}-allow-wireguard"
  project = var.project_id
  network = google_compute_network.vpn.id

  allow {
    protocol = "udp"
    ports    = [tostring(var.vpn_port)]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["wireguard"]
}

resource "google_compute_firewall" "ssh" {
  count   = length(var.ssh_allowed_cidrs) > 0 ? 1 : 0
  name    = "${var.name_prefix}-allow-ssh"
  project = var.project_id
  network = google_compute_network.vpn.id

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = var.ssh_allowed_cidrs
  target_tags   = ["wireguard"]
}

# --- Compute Instance ---

resource "google_compute_instance" "wireguard" {
  name         = "${var.name_prefix}-wireguard"
  project      = var.project_id
  zone         = var.zone
  machine_type = var.machine_type

  tags           = ["wireguard"]
  can_ip_forward = true

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-minimal-2404-lts-amd64"
      size  = 10
      type  = "pd-standard"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.vpn.id
    access_config {} # Ephemeral IP
  }

  metadata = {
    startup-script = local.startup_script
  }

  scheduling {
    preemptible                 = var.use_spot
    automatic_restart           = var.use_spot ? false : true
    provisioning_model          = var.use_spot ? "SPOT" : "STANDARD"
    instance_termination_action = var.use_spot ? "STOP" : null
  }

  lifecycle {
    create_before_destroy = true
  }
}

# --- Template Rendering ---

locals {
  server_private_ip = cidrhost(var.vpn_ipv4_cidr, 1)

  client_ips = [
    for i in range(var.client_count) : cidrhost(var.vpn_ipv4_cidr, i + 2)
  ]

  peers_config = join("\n", [
    for i in range(var.client_count) : <<-EOT
[Peer]
PublicKey = ${wireguard_asymmetric_key.clients[i].public_key}
AllowedIPs = ${local.client_ips[i]}/32
EOT
  ])

  startup_script = templatefile("${path.module}/templates/startup.sh.tpl", {
    wg_server_private_key = wireguard_asymmetric_key.server.private_key
    wg_server_address     = "${local.server_private_ip}/24"
    wg_port               = var.vpn_port
    peers_config          = local.peers_config
    network_interface     = "ens4"
    porkbun_api_key       = var.porkbun_api_key
    porkbun_secret_key    = var.porkbun_secret_key
    domain                = var.domain
    dns_subdomain         = var.dns_subdomain
  })

  client_configs = [
    for i in range(var.client_count) : templatefile("${path.module}/templates/client-config.tpl", {
      client_private_key = wireguard_asymmetric_key.clients[i].private_key
      client_address     = "${local.client_ips[i]}/24"
      server_public_key  = wireguard_asymmetric_key.server.public_key
      server_endpoint    = "${var.dns_subdomain}.${var.domain}:${var.vpn_port}"
      dns_servers        = "1.1.1.1, 8.8.8.8"
    })
  ]
}
