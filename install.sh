#!/bin/bash
# Kiosk System Installation Script
# This script installs the kiosk display system as systemd services

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER=$(whoami)
HOME_DIR=$(eval echo ~$USER)

echo "=================================="
echo "Kiosk Display System - Installer"
echo "=================================="
echo ""
echo "Installing as user: $USER"
echo "Installation directory: $SCRIPT_DIR"
echo ""

# Check if running as root
if [ "$EUID" -eq 0 ]; then 
   echo "ERROR: Please do not run this script as root or with sudo"
   echo "Run it as your regular user: ./install.sh"
   exit 1
fi

# Check for Firefox
if ! command -v firefox &> /dev/null; then
    echo "WARNING: Firefox not found. Please install Firefox first:"
    echo "  sudo apt install firefox"
    echo ""
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Check for Python3
if ! command -v python3 &> /dev/null; then
    echo "ERROR: Python3 not found. Please install Python3 first:"
    echo "  sudo apt install python3 python3-pip"
    exit 1
fi

# Check for required Python packages
echo "Checking Python dependencies..."
python3 -c "import flask" 2>/dev/null || {
    echo "Flask not found. Installing requirements..."
    pip3 install --user -r "$SCRIPT_DIR/requirements.txt"
}

# Create systemd user directory if it doesn't exist
mkdir -p ~/.config/systemd/user

# Copy service files
echo ""
echo "Installing systemd services..."

# Backend service
cp "$SCRIPT_DIR/kiosk-backend.service" ~/.config/systemd/user/kiosk-backend.service
echo "✓ Installed kiosk-backend.service"

# Display service
cp "$SCRIPT_DIR/kiosk-display.service" ~/.config/systemd/user/kiosk-display.service
echo "✓ Installed kiosk-display.service"

# Reload systemd
systemctl --user daemon-reload
echo "✓ Reloaded systemd"

# Enable services
echo ""
echo "Enabling services..."
systemctl --user enable kiosk-backend.service
systemctl --user enable kiosk-display.service
echo "✓ Services enabled"

# Enable lingering (allows services to run even when user is not logged in)
echo ""
read -p "Enable lingering? (allows kiosk to run without user login) [Y/n] " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Nn]$ ]]; then
    sudo loginctl enable-linger $USER
    echo "✓ Lingering enabled"
fi

echo ""
echo "=================================="
echo "Installation Complete!"
echo "=================================="
echo ""
echo "Commands:"
echo "  Start services:   systemctl --user start kiosk-backend kiosk-display"
echo "  Stop services:    systemctl --user stop kiosk-backend kiosk-display"
echo "  Restart services: systemctl --user restart kiosk-backend kiosk-display"
echo "  Check status:     systemctl --user status kiosk-backend kiosk-display"
echo "  View logs:        journalctl --user -u kiosk-backend -f"
echo "                    journalctl --user -u kiosk-display -f"
echo ""
read -p "Start services now? [Y/n] " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Nn]$ ]]; then
    systemctl --user start kiosk-backend
    sleep 2
    systemctl --user start kiosk-display
    echo ""
    echo "✓ Services started!"
    echo ""
    echo "Firefox should open in kiosk mode shortly..."
fi

echo ""
echo "Installation complete! 🎉"
