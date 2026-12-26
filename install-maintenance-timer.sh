#!/usr/bin/env bash
# Install the small, idempotent expiry sweep.  It only removes accounts whose
# recorded expiry date is before today; it never changes active accounts.
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'run as root' >&2; exit 1; }

cat >/etc/systemd/system/hexporn-account-cleanup.service <<'EOF'
[Unit]
Description=Hexporn expired-account cleanup
After=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/lib/hexporn-v6/maintenance-v6.sh cleanup
EOF

cat >/etc/systemd/system/hexporn-account-cleanup.timer <<'EOF'
[Unit]
Description=Daily Hexporn expired-account cleanup

[Timer]
OnCalendar=*-*-* 03:17:00
Persistent=true
RandomizedDelaySec=10m
Unit=hexporn-account-cleanup.service

[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now hexporn-account-cleanup.timer
echo 'Hexporn expired-account cleanup is scheduled daily (with a small randomized delay).'
