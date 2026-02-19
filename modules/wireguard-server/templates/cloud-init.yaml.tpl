#cloud-config
package_update: true
packages:
  - wireguard
  - curl
  - jq

write_files:
  - path: /etc/wireguard/wg0.conf
    permissions: '0600'
    content: |
      [Interface]
      PrivateKey = ${wg_server_private_key}
      Address = ${wg_server_address}
      ListenPort = ${wg_port}
      PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o ${network_interface} -j MASQUERADE
      PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o ${network_interface} -j MASQUERADE

      ${peers_config}

  - path: /usr/local/bin/update-dns.sh
    permissions: '0700'
    content: |
      #!/bin/bash
      set -euo pipefail

      MY_IP=$(curl -s https://api.ipify.org)

      # Try to edit existing record first, create if it doesn't exist
      RESPONSE=$(curl -s -X POST "https://api.porkbun.com/api/json/v3/dns/editByNameType/${domain}/A/${dns_subdomain}" \
        -H "Content-Type: application/json" \
        -d "{\"apikey\":\"${porkbun_api_key}\",\"secretapikey\":\"${porkbun_secret_key}\",\"content\":\"$MY_IP\",\"ttl\":\"300\"}")

      STATUS=$(echo "$RESPONSE" | jq -r '.status')

      if [ "$STATUS" != "SUCCESS" ]; then
        # Record doesn't exist yet, create it
        curl -s -X POST "https://api.porkbun.com/api/json/v3/dns/create/${domain}" \
          -H "Content-Type: application/json" \
          -d "{\"apikey\":\"${porkbun_api_key}\",\"secretapikey\":\"${porkbun_secret_key}\",\"type\":\"A\",\"name\":\"${dns_subdomain}\",\"content\":\"$MY_IP\",\"ttl\":\"300\"}"
      fi

      echo "$(date): DNS updated ${dns_subdomain}.${domain} -> $MY_IP (status: $STATUS)" >> /var/log/dns-update.log

  - path: /etc/systemd/system/update-dns.service
    content: |
      [Unit]
      Description=Update Porkbun DNS with current IP
      After=network-online.target
      Wants=network-online.target

      [Service]
      Type=oneshot
      ExecStart=/usr/local/bin/update-dns.sh

      [Install]
      WantedBy=multi-user.target

runcmd:
  - sysctl -w net.ipv4.ip_forward=1
  - echo "net.ipv4.ip_forward=1" >> /etc/sysctl.d/99-wireguard.conf
  - systemctl enable --now wg-quick@wg0
  - systemctl enable --now update-dns.service
