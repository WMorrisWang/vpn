[Interface]
PrivateKey = ${client_private_key}
Address = ${client_address}
DNS = ${dns_servers}

[Peer]
PublicKey = ${server_public_key}
Endpoint = ${server_endpoint}
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
