#!/usr/bin/env bash
# Enable every Hexporn-managed unit that is installed on this VPS.  Existing
# running units are left running; inactive installed units are started.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'run as root' >&2; exit 1; }
units='hexporn-xray hexporn-xray-cleanup.timer ssh cron certbot.timer hexporn-health.timer hexporn-v6-dropbear hexporn-v6-ssh-backend hexporn-v6-sshws hexporn-v6-payloadgate hexporn-v6-tlsmux hexporn-hcr hexporn-hcr-tls hexporn-bhttp hexporn-bhttp-alt.socket hexporn-v6-udp-routing hexporn-v6-wireguard-nat hexporn-openvpn-nat hexporn-openvpn-udp hexporn-openvpn-tcp hexporn-openvpn-gateway hexporn-openvpn-stunnel hexporn-openvpn-bshield hysteria1-server hysteria2-server wg-quick@wg0 hexporn-slowdns zivpn hexporn-badvpn hexporn-udp-custom hexporn-socksip-network hexporn-socksip hexporn-account-cleanup.timer hexporn-firewall-migration nginx haproxy'
failed_units=()
runtime_env="${V6_STATE_DIR:-/etc/hexporn-v6}/runtime.env"
[[ ! -r "$runtime_env" ]] || source "$runtime_env"
cert_file="${V6_CERT_FILE:-${V6_STORED_CERT_FILE:-}}"
units+=' hexporn-slipstream hexporn-dns-dispatch'
units+=' hexporn-bhttp2 hexporn-bhttp-mux'
units+=' hexporn-fastdns hexporn-udpx hexporn-masterdns'
for unit in $units; do
  if [[ $unit == certbot.timer && "$cert_file" == /etc/hexporn-v6/self-signed/*/fullchain.pem ]]; then continue; fi
  stopped_unit="$unit"; [[ $stopped_unit == *.service || $stopped_unit == *.socket || $stopped_unit == *.timer ]] || stopped_unit+=.service
  if [[ -f ${V6_STATE_DIR:-/etc/hexporn-v6}/stopped-services/$stopped_unit ]]; then
    echo "Kept operator-stopped: $unit"; continue
  fi
  if [[ $unit == hexporn-v6-ssh-backend && ! -s ${V6_STATE_DIR:-/etc/hexporn-v6}/ssh-capacity.env ]]; then continue; fi
  if systemctl cat "$unit" >/dev/null 2>&1; then
    if ! systemctl enable --now "$unit"; then
      failed_units+=("$unit")
    elif ! systemctl is-enabled --quiet "$unit" || ! systemctl is-active --quiet "$unit"; then
      failed_units+=("$unit")
    fi
  fi
done
if ((${#failed_units[@]})); then
  printf 'Could not enable/start: %s\n' "${failed_units[@]}" >&2
  exit 1
fi
echo 'Installed Hexporn services are active and enabled for boot.'
