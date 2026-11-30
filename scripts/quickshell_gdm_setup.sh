#!/usr/bin/env bash
# Setup Quickshell lockscreen as GDM greeter (login screen)
# This script creates a user systemd service and configures GDM to start it.

set -euo pipefail

SERVICE_DIR="$HOME/.config/systemd/user"
SERVICE_FILE="$SERVICE_DIR/quickshell-lock.service"

cat > "$SERVICE_FILE" <<'EOF'
[Unit]
Description=Quickshell lockscreen (used as login greeter)
After=graphical-session.target
PartOf=graphical-session.target

[Service]
Type=simple
ExecStart=/usr/bin/quickshell --run "LockService.lock()"
Restart=on-failure

[Install]
WantedBy=graphical-session.target
EOF

# Reload systemd daemon and enable the service
systemctl --user daemon-reload
systemctl --user enable --now quickshell-lock.service

echo "Quickshell lock service enabled for user."

# Configure GDM to start the service on login (requires sudo)
# This writes a snippet under /etc/gdm/custom.conf.d if the directory exists.
GDM_CONF_DIR="/etc/gdm/custom.conf.d"
if [ -d "$GDM_CONF_DIR" ]; then
  sudo tee "$GDM_CONF_DIR/quickshell-gdm.conf" > /dev/null <<'EOF2'
[daemon]
# Use a custom greeter command that starts the user service
GreeterExec=/usr/bin/systemctl --user start quickshell-lock.service
EOF2
  echo "GDM configured to start Quickshell lockscreen."
else
  echo "GDM configuration directory $GDM_CONF_DIR not found. Please configure GDM manually."
fi

# Restart GDM (may log you out)
# sudo systemctl restart gdm

echo "Setup complete. Reboot to see Quickshell lockscreen as login screen."