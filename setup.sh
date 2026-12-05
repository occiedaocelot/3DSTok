#!/usr/bin/env bash
# One-command 3DSTok server setup for a fresh Ubuntu 24.04 cloud computer
# (e.g. Oracle Cloud "Always Free"). Run it again any time to update - accounts
# and videos are kept.
#
#   curl -fsSL https://raw.githubusercontent.com/occiedaocelot/3DSTok/main/setup.sh | sudo bash -s -- YOUR_USERNAME
#
# YOUR_USERNAME = your 3DSTok account name; it becomes the admin who can remove videos.
set -euo pipefail

REPO="${REPO:-https://github.com/occiedaocelot/3DSTok}"
ADMIN="${1:-}"
APP=/opt/3dstok
DATA=/var/lib/3dstok

if [ "$(id -u)" != "0" ]; then echo "Run with sudo"; exit 1; fi

echo "==> Installing Node.js, ffmpeg, unzip, git"
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y nodejs ffmpeg unzip git patch iptables-persistent >/dev/null

echo "==> Downloading 3DSTok from $REPO"
rm -rf /tmp/3dstok-src && git clone --depth 1 "$REPO" /tmp/3dstok-src
ZIP=$(find /tmp/3dstok-src -maxdepth 2 -iname '3DSTok*.zip' | head -n 1)
if [ -n "$ZIP" ]; then
  rm -rf /tmp/3dstok-unz && mkdir -p /tmp/3dstok-unz && unzip -q "$ZIP" -d /tmp/3dstok-unz
  ROOT=$(dirname "$(find /tmp/3dstok-unz -name Makefile | head -n 1)")
  for P in $(ls /tmp/3dstok-src/*.patch 2>/dev/null | sort); do echo "Applying $P"; patch -p2 -d "$ROOT" < "$P"; done
  SRV="$ROOT/server"
else
  SRV=$(dirname "$(find /tmp/3dstok-src -name server.js | head -n 1)")
fi
mkdir -p "$APP" "$DATA"
cp -r "$SRV"/. "$APP"/
id 3dstok >/dev/null 2>&1 || useradd --system --home "$DATA" --shell /usr/sbin/nologin 3dstok
chown -R 3dstok:3dstok "$DATA"

echo "==> Creating the always-on service (port 80)"
cat > /etc/systemd/system/3dstok.service <<EOF
[Unit]
Description=3DSTok server
After=network-online.target

[Service]
User=3dstok
Environment=PORT=80
Environment=DATA_DIR=$DATA
Environment=ADMINS=$ADMIN
WorkingDirectory=$APP
ExecStart=/usr/bin/node $APP/server.js
Restart=always
RestartSec=3
AmbientCapabilities=CAP_NET_BIND_SERVICE

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now 3dstok
systemctl restart 3dstok

echo "==> Opening port 80 in the firewall"
if ! iptables -C INPUT -p tcp --dport 80 -j ACCEPT 2>/dev/null; then
  iptables -I INPUT 1 -p tcp --dport 80 -j ACCEPT
  netfilter-persistent save >/dev/null 2>&1 || true
fi

IP=$(curl -fsS -4 https://ifconfig.me 2>/dev/null || hostname -I | awk '{print $1}')
sleep 2
if systemctl is-active --quiet 3dstok; then
  echo
  echo "3DSTok is online!"
  echo "  Server address:  http://$IP"
  echo "  Put that in GitHub -> Settings -> Secrets and variables -> Actions -> Variables -> SERVER_URL"
else
  echo "Something went wrong - see: journalctl -u 3dstok -n 50"
fi
