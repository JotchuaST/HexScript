#!/usr/bin/env bash
# Read-only HCR diagnostics.
set -uo pipefail
printf '%s\n' '=== HCR service ==='
systemctl status hexporn-hcr.service hexporn-hcr-tls.service --no-pager --full || true
printf '%s\n' '=== HCR launch settings ==='
systemctl show hexporn-hcr.service hexporn-hcr-tls.service -p ExecStart --no-pager || true
printf '%s\n' '=== HCR and SSH listeners / connections ==='
ss -ltnp | grep -E 'hcr-server|:22[[:space:]]' || true
ss -tnp | grep 'hcr-server' || true
printf '%s\n' '=== Recent HCR logs ==='
journalctl -u hexporn-hcr.service -u hexporn-hcr-tls.service -n 60 --no-pager || true
