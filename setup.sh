#!/usr/bin/env bash
# 3DSTok server setup for a home computer running Ubuntu Server 24.04 (or Debian 12+).
# Run it again any time to update. Accounts and videos are kept.
#
#   sudo bash setup.sh ADMIN1,ADMIN2
#
# ADMIN1,ADMIN2 = the 3DSTok usernames allowed to approve videos.
# It listens on port 3000 on your home network. It does not touch the firewall or router.
set -euo pipefail
REPO="${REPO:-https://github.com/occiedaocelot/3DSTok}"
ADMINS="${1:-}"; PORT="${PORT:-3000}"; MAX_DISK_GB="${MAX_DISK_GB:-50}"
APP=/opt/3dstok; DATA=/var/lib/3dstok; CONF=/etc/3dstok.env

[ "$(id -u)" = 0 ] || { echo "Run it with sudo"; exit 1; }
if [ -z "$ADMINS" ] && [ -f "$CONF" ]; then ADMINS=$(sed -n 's/^ADMINS=//p' "$CONF"); fi
[[ "$ADMINS" =~ ^[A-Za-z0-9_.]{3,20}(,[A-Za-z0-9_.]{3,20})*$ ]] || { echo "Add the admin usernames, like:  sudo bash setup.sh name1,name2"; exit 1; }

echo "==> Installing Node.js, ffmpeg, git"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nodejs ffmpeg unzip git patch curl >/dev/null

echo "==> Getting 3DSTok"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git clone -q --depth 1 "$REPO" "$T/src"
ZIP=$(find "$T/src" -maxdepth 2 -iname '3DSTok*.zip' | sort -V | tail -n 1)
if [ -n "$ZIP" ]; then
  unzip -q "$ZIP" -d "$T/x"; ROOT=$(dirname "$(find "$T/x" -name Makefile | head -n 1)")
  for P in $(ls "$T"/src/*.patch 2>/dev/null | sort -V); do echo "    applying $(basename "$P")"; patch -s -p2 -d "$ROOT" < "$P"; done
  SRV="$ROOT/server"
else SRV=$(dirname "$(find "$T/src" -name server.js | head -n 1)"); fi
[ -f "$SRV/public/admin.html" ] || { echo "This copy of 3DSTok is older than 1.3 (no approval page). Upload update-v1.3.patch to the repo first."; exit 1; }

id 3dstok >/dev/null 2>&1 || useradd --system --home "$DATA" --shell /usr/sbin/nologin 3dstok
mkdir -p "$APP" "$DATA"; cp -r "$SRV"/. "$APP"/; chown -R 3dstok:3dstok "$DATA"; chmod 700 "$DATA"
printf 'PORT=%s\nDATA_DIR=%s\nADMINS=%s\nMAX_DISK_GB=%s\n' "$PORT" "$DATA" "$ADMINS" "$MAX_DISK_GB" > "$CONF"

echo "==> Starting it, and making it start by itself after a restart"
cat > /etc/systemd/system/3dstok.service <<EOF
[Unit]
Description=3DSTok server
After=network-online.target
Wants=network-online.target

[Service]
User=3dstok
EnvironmentFile=$CONF
WorkingDirectory=$APP
ExecStart=/usr/bin/node $APP/server.js
Restart=always
RestartSec=3
# it can only write to its own data folder and can't gain more access
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
PrivateDevices=yes
ReadWritePaths=$DATA
MemoryMax=2G

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload; systemctl enable -q 3dstok; systemctl restart 3dstok; sleep 3
if curl -fsS "http://127.0.0.1:$PORT/api/trending" >/dev/null; then
  echo; echo "3DSTok is running!"
  journalctl -u 3dstok -n 5 -o cat --no-pager
  echo "Approve videos at:  http://$(hostname -I | awk '{print $1}'):$PORT/admin"
else echo "It didn't start. Look here:  journalctl -u 3dstok -n 50"; exit 1; fi
