#!/bin/bash
# Poker timer for the TV Pi. Safe to run again. Reuses the Quiet Knives service (qk-tv) and leaves it working.
set -e
[ "$(id -u)" -ne 0 ] || { echo "Run this as your normal user, without sudo."; exit 1; }
command -v cage >/dev/null && command -v chromium >/dev/null || { sudo apt update; sudo apt install -y cage chromium pipewire-audio; }
DIR=$(cd "$(dirname "$0")" && pwd)
# Carry over a game from the first, non-git install
if [ -f ~/poker/state.json ] && [ ! -f "$DIR/state.json" ]; then cp ~/poker/state.json "$DIR/"; fi

# 1. The page and phone remote, always on
sudo tee /etc/systemd/system/poker-web.service >/dev/null <<EOF
[Unit]
Description=Poker timer page
After=network.target

[Service]
User=$USER
ExecStart=/usr/bin/python3 $DIR/server.py
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

# 2. The TV screen: a copy of qk-tv that opens the timer
OLD=/etc/systemd/system/qk-tv.service
NEW=/etc/systemd/system/poker-tv.service
if [ -f "$OLD" ]; then
  sed -E -e 's#https?://[^ "]+#http://localhost:8080/?tv=1#' -e '/^EnvironmentFile=/d' -e 's/^Description=.*/Description=Poker timer TV/' "$OLD" | sudo tee "$NEW" >/dev/null
else
  sudo tee "$NEW" >/dev/null <<EOF
[Unit]
Description=Poker timer TV
After=systemd-user-sessions.service
Conflicts=getty@tty1.service

[Service]
User=$USER
PAMName=login
TTYPath=/dev/tty1
StandardInput=tty
StandardOutput=journal
StandardError=journal
ExecStart=/usr/bin/cage -- /usr/bin/chromium --kiosk --ozone-platform=wayland --password-store=basic --no-memcheck --autoplay-policy=no-user-gesture-required http://localhost:8080/?tv=1
EOF
fi
sudo mkdir -p "$NEW.d"
if [ -d "$OLD.d" ]; then sudo cp "$OLD.d"/*.conf "$NEW.d/" 2>/dev/null || true; fi
# Only one of the two can hold the TV, so starting either stops the other
sudo tee "$NEW.d/zz-poker.conf" >/dev/null <<'EOF'
[Unit]
Wants=poker-web.service
After=poker-web.service qk-tv.service
Conflicts=qk-tv.service

[Service]
Environment=WLR_LIBINPUT_NO_DEVICES=1
EOF

# 3. Same style of launcher as tv.sh
chmod +x "$DIR/poker.sh"
ln -sf "$DIR/poker.sh" ~/poker.sh

RULE=$(mktemp)
echo "$USER ALL=(root) NOPASSWD: /usr/bin/systemctl restart poker-tv, /usr/bin/systemctl stop poker-tv, /usr/bin/systemctl restart poker-web" > "$RULE"
sudo visudo -cqf "$RULE" && sudo install -m 440 -o root -g root "$RULE" /etc/sudoers.d/poker-tv
rm -f "$RULE"

sudo systemctl daemon-reload
sudo systemctl enable poker-web
sudo systemctl restart poker-web
echo "SETUP DONE"
~/poker.sh
