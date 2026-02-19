#!/bin/bash
set -euo pipefail

# --- DNS update function (runs on every boot) ---
update_dns() {
  local MY_IP
  MY_IP=$(curl -s --retry 3 --retry-delay 2 https://api.ipify.org)

  if [ -z "$MY_IP" ]; then
    echo "$(date): ERROR - could not determine public IP" >> /var/log/dns-update.log
    return 1
  fi

  # Delete existing record first (ignore errors if it doesn't exist)
  curl -s -X POST "https://api.porkbun.com/api/json/v3/dns/deleteByNameType/${domain}/A/${dns_subdomain}" \
    -H "Content-Type: application/json" \
    -d '{"apikey":"${porkbun_api_key}","secretapikey":"${porkbun_secret_key}"}' > /dev/null 2>&1 || true

  # Create fresh record
  local RESPONSE
  RESPONSE=$(curl -s -X POST "https://api.porkbun.com/api/json/v3/dns/create/${domain}" \
    -H "Content-Type: application/json" \
    -d '{"apikey":"${porkbun_api_key}","secretapikey":"${porkbun_secret_key}","type":"A","name":"${dns_subdomain}","content":"'"$MY_IP"'","ttl":"300"}')

  echo "$(date): DNS ${dns_subdomain}.${domain} -> $MY_IP | $RESPONSE" >> /var/log/dns-update.log
}

# If already provisioned, just update DNS
if [ -f /etc/wireguard/wg0.conf ]; then
  update_dns
  exit 0
fi

# --- First boot: install and configure ---

apt-get update
apt-get install -y wireguard curl jq iptables

# Enable IP forwarding
sysctl -w net.ipv4.ip_forward=1
echo "net.ipv4.ip_forward=1" >> /etc/sysctl.d/99-wireguard.conf

# Write WireGuard config
cat > /etc/wireguard/wg0.conf << 'WGEOF'
[Interface]
PrivateKey = ${wg_server_private_key}
Address = ${wg_server_address}
ListenPort = ${wg_port}
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o ${network_interface} -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o ${network_interface} -j MASQUERADE

${peers_config}
WGEOF

chmod 600 /etc/wireguard/wg0.conf

# Start WireGuard
systemctl enable --now wg-quick@wg0

# Update DNS
update_dns
