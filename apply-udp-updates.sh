#!/usr/bin/env bash
set -euo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"
[[ $EUID -eq 0 ]] || { echo 'run as root' >&2; exit 1; }
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
[[ -s /etc/hexporn-v6/routes.json ]] || { echo 'install Hexporn first' >&2; exit 1; }
backup="/var/backups/hexporn-v6/udp-$(date -u +%Y%m%dT%H%M%SZ)"
install -d -m 700 "$backup" /usr/local/libexec
cp /etc/hexporn-v6/routes.json "$backup/routes.json"
if ! command -v nft >/dev/null 2>&1; then
  apt-get update
  apt-get install -y nftables
fi
nft list ruleset > "$backup/nftables.rules"
# Read-only snapshot if a previous release installed iptables; do not install it.
if command -v iptables-save >/dev/null 2>&1; then iptables-save > "$backup/iptables.rules"; fi
[[ ! -f /usr/local/libexec/hexporn-v6-udp-routing ]] || cp /usr/local/libexec/hexporn-v6-udp-routing "$backup/udp-routing.sh"
echo 'Updating UDP ranges. UDP Custom clients must use 50001-65535 afterward.'
bash "$script_dir/socksip-install.sh"
install -m 700 "$script_dir/udp-routing.sh" /usr/local/libexec/hexporn-v6-udp-routing
systemctl enable --now hexporn-socksip-network.service
systemctl restart hexporn-socksip-network.service
bash "$script_dir/udp-routing.sh" check
systemctl restart hexporn-v6-udp-routing.service
systemctl enable --now hexporn-socksip.service
systemctl restart hexporn-socksip.service
bash "$script_dir/refresh-menu-v6.sh"
if systemctl cat hexporn-v6-wireguard-nat.service >/dev/null 2>&1; then systemctl restart hexporn-v6-wireguard-nat.service; fi
bash "$script_dir/apply-legacy-udp-fix.sh"
systemctl is-active --quiet hexporn-v6-udp-routing hexporn-socksip-network hexporn-socksip
echo "UDP update applied; backup: $backup"
echo 'Client tests required: UDP Custom port 53000; SocksIP UDP port 2000, VPS IPv4 and managed SSH credentials.'
