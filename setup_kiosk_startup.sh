#!/bin/bash
# Kiosk Startup Setup Script
# This script sets up the kiosk to automatically start on PC boot
# and opens Firefox in fullscreen mode

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER=$(whoami)
HOME_DIR=$(eval echo ~$USER)

echo "========================================"
echo "Kiosk Auto-Start Setup"
echo "========================================"
echo ""
echo "User: $USER"
echo "Installation directory: $SCRIPT_DIR"
echo ""

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
   echo "ERROR: Please do not run this script as root or with sudo"
   echo "Run it as your regular user: ./setup_kiosk_startup.sh"
   exit 1
fi

# Check for Firefox
if ! command -v firefox &> /dev/null; then
    echo "ERROR: Firefox not found. Please install Firefox first:"
    echo "  sudo apt install firefox"
    exit 1
fi

# Check for Python3
if ! command -v python3 &> /dev/null; then
    echo "ERROR: Python3 not found. Please install Python3 first:"
    echo "  sudo apt install python3 python3-pip"
    exit 1
fi

# Install Python dependencies
echo "Installing Python dependencies..."
if [ -f "$SCRIPT_DIR/requirements.txt" ]; then
    pip3 install --user -r "$SCRIPT_DIR/requirements.txt"
    echo "✓ Python dependencies installed"
else
    echo "WARNING: requirements.txt not found"
fi

# Create systemd user directory
mkdir -p ~/.config/systemd/user

# Create backend service file
echo ""
echo "Creating systemd service files..."

cat > ~/.config/systemd/user/kiosk-backend.service << EOF
[Unit]
Description=Kiosk Backend Server
After=network.target

[Service]
Type=simple
WorkingDirectory=$SCRIPT_DIR
ExecStart=/usr/bin/python3 $SCRIPT_DIR/backend.py
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=default.target
EOF
echo "✓ Created kiosk-backend.service"

# Create display service file with Firefox fullscreen
cat > ~/.config/systemd/user/kiosk-display.service << EOF
[Unit]
Description=Kiosk Frontend Display (Firefox Fullscreen)
After=network.target graphical.target
Wants=kiosk-backend.service

[Service]
Type=simple
Environment=DISPLAY=:0
Environment=XAUTHORITY=$HOME_DIR/.Xauthority
ExecStartPre=/bin/sleep 5
ExecStart=/usr/bin/firefox --kiosk --private-window http://localhost:5000
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=default.target
EOF
echo "✓ Created kiosk-display.service"

# Reload systemd
echo ""
echo "Reloading systemd..."
systemctl --user daemon-reload
echo "✓ Systemd reloaded"

# Enable services
echo ""
echo "Enabling services to start on boot..."
systemctl --user enable kiosk-backend.service
systemctl --user enable kiosk-display.service
echo "✓ Services enabled"

# Enable lingering
echo ""
echo "Enabling lingering (allows services to run without user login)..."
sudo loginctl enable-linger $USER

# Check if lingering was enabled successfully
if loginctl show-user $USER | grep -q "Linger=yes"; then
    echo "✓ Lingering enabled successfully"
else
    echo "WARNING: Lingering may not be enabled. You may need to run:"
    echo "  sudo loginctl enable-linger $USER"
fi

echo ""
echo "========================================"
echo "Setup Complete!"
echo "========================================"
echo ""
echo "Services installed:"
echo "  • kiosk-backend.service  - Runs the Python backend on port 5000"
echo "  • kiosk-display.service  - Opens Firefox in fullscreen kiosk mode"
echo ""
echo "Useful commands:"
echo "  Start:    systemctl --user start kiosk-backend kiosk-display"
echo "  Stop:     systemctl --user stop kiosk-backend kiosk-display"
echo "  Restart:  systemctl --user restart kiosk-backend kiosk-display"
echo "  Status:   systemctl --user status kiosk-backend kiosk-display"
echo "  Logs:     journalctl --user -u kiosk-backend -f"
echo "            journalctl --user -u kiosk-display -f"
echo ""
echo "Exit Firefox kiosk mode:"
echo "  • Press F11 to exit fullscreen"
echo "  • Press Alt+F4 or Ctrl+Q to quit"
echo "  • Press Ctrl+Alt+F2 to switch to TTY2"
echo ""
echo "Next steps:"
echo "  1. Review AUTO_LOGIN_GUIDE.md for auto-login setup"
echo "  2. Reboot your system to test auto-start"
echo "  3. Or start services now with:"
echo "     systemctl --user start kiosk-backend kiosk-display"
echo ""

read -p "Start services now? [Y/n] " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Nn]$ ]]; then
    echo ""
    echo "Starting services..."
    systemctl --user start kiosk-backend
    sleep 3
    systemctl --user start kiosk-display
    echo ""
    echo "✓ Services started!"
    echo ""
    echo "Firefox should open in fullscreen kiosk mode shortly..."
    echo "The kiosk will automatically start on next boot."
fi

echo ""
echo "Setup complete! 🚀"
echo ""
