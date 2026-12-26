# Multi Script

Ejecuta como `root` en Debian 13 (recomendado). Ingresa un token de la API DNS de Cloudflare para solicitar un certificado de Let's Encrypt, o déjalo vacío para generar uno autofirmado.

## Instalación

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/JotchuaST/HexScript/main/install-hexporn.sh)
```

Si descargaste un archivo comprimido, extráelo y ejecuta:

```bash
chmod +x *.sh
bash ./install-hexporn.sh
```

## Protocolos y puertos

| Servicio | Puertos públicos / ruta |
|---|---|
| OpenSSH / Dropbear | TCP22 / TCP143 |
| SSH WebSocket | 80, 8080, 8880, 2082, 2086 |
| SSH SSL and SSH WebSocket TLS | 443 |
| Xray VLESS / VMess WS and HTTPUpgrade | 443 TLS |
| Xray VLESS XHTTP | 443 TLS |
| Xray Trojan WebSocket | 443 TLS |
| Xray VLESS REALITY + Vision | 443 TCP |
| Xray VLESS / VMess / Trojan gRPC | 443 TLS, HTTP/2 |
| Shadowsocks 2022 | 8388 TCP |
| OpenVPN WebSocket | 80, 8080, 8880; ruta `/openvpn` |
| OpenVPN TLS | 8433; ruta `/openvpn` |
| OpenVPN | TCP/UDP 1194 |
| UDPx | UDP 1707; requiere perfil y cuenta OpenVPN |
| FastDNS UDP | 5454; requiere perfil y cuenta OpenVPN |
| JTHCP / BHTTP v1 / BHTTP v2 | 90, 8081, 8180 |
| HCR | 8881 NTLS / 8444 TLS |
| DNSTT | UDP 53 |
| VayDNS | UDP 53, DoT 853; usa cuenta y clave DNSTT |
| Slipstream | UDP 53; usa un NS independiente |
| MasterDNS | UDP 53; usa un NS independiente |
| Hysteria 2 | UDP 443 |
| WireGuard | UDP 4000 |
| ZiVPN | UDP 6000-19999 |
| Hysteria 1 | UDP 20000-50000 |
| UDP Custom | UDP 50001-65535 |
| SocksIP | UDP 1195-1706, 1708-3999 |
| ICMP | ICMP Echo |
| BadVPN | 7300 |

Abre el menú con el comando `menu`.
