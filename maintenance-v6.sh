#!/usr/bin/env bash
# GF-inspired operational helpers.  Each mutation is explicit; this script
# never overwrites service configuration or restores a backup automatically.
set -euo pipefail
state_dir="${V6_STATE_DIR:-/etc/hexporn-v6}"
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
die() { echo "Mantenimiento de Hexporn: $*" >&2; exit 1; }
[[ $EUID -eq 0 ]] || die 'ejecuta como root'

monitor() {
  echo '═══ ACTIVE HEXPORN CONNECTIONS ═══'
  echo
  ss -Hntup 2>/dev/null | awk '$5 !~ /127\.0\.0\.1|\[::1\]/ {print}' || true
  echo
  echo 'Pares WireGuard:'
  wg show 2>/dev/null || echo 'WireGuard no está instalado ni activo.'
}
restart() {
  case "${1:-}" in
    xray) units='hexporn-xray' ;;
    hcr) units='hexporn-hcr' ;;
    hcrtls) units='hexporn-hcr-tls' ;;
    fastdns) units='hexporn-fastdns' ;;
    udpx) units='hexporn-udpx' ;;
    masterdns) units='hexporn-masterdns' ;;
    icmp) units='hexporn-icmp' ;;
    bhttp) bash "$script_dir/restart-bhttp.sh"; return ;;
    ssh) units='nginx haproxy hexporn-v6-dropbear hexporn-v6-ssh-backend hexporn-v6-sshws hexporn-v6-payloadgate hexporn-v6-tlsmux hexporn-hcr hexporn-hcr-tls hexporn-bhttp hexporn-bhttp-alt.socket' ;;
    udp) units='hexporn-v6-udp-routing hexporn-slowdns hysteria1-server hysteria2-server zivpn hexporn-badvpn hexporn-udp-custom hexporn-socksip-network hexporn-socksip' ;;
    openvpn) units='hexporn-openvpn-nat hexporn-openvpn-udp hexporn-openvpn-tcp hexporn-openvpn-gateway hexporn-openvpn-stunnel hexporn-openvpn-bshield' ;;
    wireguard) units='hexporn-v6-wireguard-nat wg-quick@wg0' ;;
    all) units='hexporn-xray hexporn-v6-dropbear hexporn-v6-ssh-backend hexporn-v6-sshws hexporn-v6-payloadgate hexporn-v6-tlsmux hexporn-hcr hexporn-hcr-tls hexporn-bhttp hexporn-bhttp-alt.socket hexporn-v6-udp-routing hexporn-v6-wireguard-nat hexporn-slowdns hysteria1-server hysteria2-server zivpn hexporn-badvpn hexporn-udp-custom hexporn-socksip-network hexporn-socksip hexporn-openvpn-nat hexporn-openvpn-udp hexporn-openvpn-tcp hexporn-openvpn-gateway hexporn-openvpn-stunnel hexporn-openvpn-bshield wg-quick@wg0 nginx haproxy' ;;
    *) die 'Uso: maintenance-v6.sh restart {ssh|xray|udp|openvpn|wireguard|hcr|hcrtls|bhttp|fastdns|udpx|masterdns|icmp|all}' ;;
  esac
  if [[ ${1:-} == udp || ${1:-} == all ]]; then units+=' hexporn-slipstream hexporn-dns-dispatch hexporn-masterdns'; fi
  if [[ ${1:-} == udp || ${1:-} == openvpn || ${1:-} == all ]]; then units+=' hexporn-fastdns hexporn-udpx'; fi
  for unit in $units; do
    [[ $unit != hexporn-bhttp-alt.socket ]] || continue
    if [[ $unit == hexporn-bhttp ]]; then
      if systemctl cat "$unit" >/dev/null 2>&1; then bash "$script_dir/restart-bhttp.sh" || echo 'Falló el reinicio de BHTTP.' >&2; fi
      continue
    fi
    systemctl cat "$unit" >/dev/null 2>&1 || { printf '%-45s no instalado\n' "$unit"; continue; }
    systemctl try-restart "$unit" || printf '%-45s falló el reinicio\n' "$unit"
  done
}
backup() {
  umask 077
  local stamp out partial path
  local -a paths=(etc/hexporn-v6 etc/ssh etc/systemd/system)
  for path in "${paths[@]}"; do
    [[ -d "/$path" ]] || { printf 'Falta el directorio requerido para el respaldo: /%s\n' "$path" >&2; return 1; }
  done
  for path in etc/slowdns etc/hexporn-app-auth etc/hysteria1 etc/hysteria2 etc/zivpn \
              etc/openvpn etc/wireguard etc/haproxy etc/nginx etc/letsencrypt \
              etc/hexporn-dns-dispatch var/lib/hexporn-slipstream-test var/lib/hexporn-udpx; do
    [[ ! -e "/$path" ]] || paths+=("$path")
  done
  stamp="$(date -u +%Y%m%dT%H%M%SZ)" || return 1
  partial="$(mktemp "/root/hexporn-backup-$stamp.XXXXXXXX.partial")" || return 1
  out="${partial%.partial}.tgz"
  if ! tar -czf "$partial" -C / -- "${paths[@]}" ||
     ! tar -tzf "$partial" >/dev/null || ! mv -- "$partial" "$out"; then
    rm -f -- "$partial"
    printf 'Falló el respaldo. Revisa los errores anteriores.\n' >&2
    return 1
  fi
  printf 'Respaldo creado: %s\n' "$out"
}
cleanup_json() {
  local file="$1" key="$2" script="$3" today value
  [[ -f "$file" ]] || return 0
  today="$(date -u +%F)"
  while IFS= read -r value; do
    [[ -n "$value" ]] && V6_DELETE_EXPIRED_ONLY=1 bash "$script_dir/$script" delete "$value"
  done < <(jq -r --arg today "$today" ".[] | select(.expiresAt < \$today) | .$key" "$file")
}
cleanup() {
  if [[ -s "$state_dir/xray-settings.json" ]]; then bash "$script_dir/xray-accounts.sh" cleanup; fi
  bash "$script_dir/ssh-accounts.sh" cleanup || true
  bash "$script_dir/wireguard-accounts.sh" cleanup || true
  cleanup_json "$state_dir/hysteria1-users.json" name hysteria1-accounts.sh
  cleanup_json "$state_dir/hysteria2-users.json" name hysteria2-accounts.sh
  cleanup_json "$state_dir/zivpn-users.json" password zivpn-accounts.sh
  cleanup_json "$state_dir/openvpn-users.json" name openvpn-accounts.sh
  echo 'Se limpiaron las cuentas administradas por Hexporn vencidas donde corresponde.'
}
logs() {
  local unit item
  local -a journal_units=()
  case "${1:-}" in
    xray) unit='hexporn-xray.service' ;;
    ssh) unit='hexporn-v6-sshws.service hexporn-v6-payloadgate.service hexporn-v6-tlsmux.service hexporn-v6-ssh-backend.service' ;;
    openvpn) unit='hexporn-openvpn-gateway.service hexporn-openvpn-stunnel.service hexporn-openvpn-bshield.service' ;;
    bhttp) unit='hexporn-bhttp.service hexporn-bhttp2.service hexporn-bhttp-mux.service hexporn-bhttp-alt.socket hexporn-bhttp-alt.service' ;;
    hcr) unit='hexporn-hcr.service hexporn-hcr-tls.service' ;;
    socksip) unit='hexporn-socksip.service' ;;
    hysteria1) unit='hysteria1-server.service' ;;
    fastdns) unit='hexporn-fastdns.service' ;;
    udpx) unit='hexporn-udpx.service' ;;
    masterdns) unit='hexporn-masterdns.service' ;;
    icmp) unit='hexporn-icmp.service' ;;
    hysteria2) unit='hysteria2-server.service' ;;
    wireguard) unit='wg-quick@wg0.service' ;;
    zivpn) unit='zivpn.service' ;;
    slowdns) unit='hexporn-slowdns.service' ;;
    udpcustom) unit='hexporn-udp-custom.service hexporn-badvpn.service' ;;
    *) die 'Uso: maintenance-v6.sh logs {ssh|xray|openvpn|hysteria1|hysteria2|wireguard|zivpn|slowdns|udpcustom|socksip|hcr|bhttp}' ;;
  esac
  for item in $unit; do journal_units+=(-u "$item"); done
  journalctl --no-pager -n 100 "${journal_units[@]}"
}
case "${1:-}" in
  monitor) monitor ;;
  restart) restart "${2:-}" ;;
  backup) backup ;;
  cleanup) cleanup ;;
  logs) logs "${2:-}" ;;
  *) die 'Uso: maintenance-v6.sh {monitor|restart GRUPO|backup|cleanup|logs GRUPO}' ;;
esac
