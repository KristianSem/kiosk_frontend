# Kiosk Display System - Systemd Services

## Overview

This system runs a kiosk display with automatic startup using systemd services.

## Components

- **kiosk-backend.service**: Runs the Python Flask backend server on port 5000
- **kiosk-display.service**: Launches Firefox in kiosk mode displaying the frontend

## Installation

### Quick Install

```bash
cd /home/ci/kiosk_frontend
./install.sh
```

The installer will:
1. Check for required dependencies (Firefox, Python3)
2. Install Python packages if needed
3. Set up systemd user services
4. Enable services to start on boot
5. Optionally enable lingering (run without login)
6. Start the services

### Manual Installation

If you prefer to install manually:

```bash
# 1. Install Python dependencies
pip3 install --user -r requirements.txt

# 2. Create systemd user directory
mkdir -p ~/.config/systemd/user

# 3. Copy service files (replace 'ci' with your username)
sed 's/%u/ci/g' kiosk-backend.service > ~/.config/systemd/user/kiosk-backend.service
sed 's/%u/ci/g' kiosk-display.service > ~/.config/systemd/user/kiosk-display.service

# 4. Reload systemd
systemctl --user daemon-reload

# 5. Enable services
systemctl --user enable kiosk-backend.service
systemctl --user enable kiosk-display.service

# 6. Enable lingering (optional - allows services without login)
sudo loginctl enable-linger $USER

# 7. Start services
systemctl --user start kiosk-backend
systemctl --user start kiosk-display
```

## Usage

### Start/Stop Services

```bash
# Start both services
systemctl --user start kiosk-backend kiosk-display

# Stop both services
systemctl --user stop kiosk-backend kiosk-display

# Restart both services
systemctl --user restart kiosk-backend kiosk-display
```

### Check Status

```bash
# Check service status
systemctl --user status kiosk-backend
systemctl --user status kiosk-display

# Check if services are enabled
systemctl --user is-enabled kiosk-backend kiosk-display
```

### View Logs

```bash
# View backend logs (live)
journalctl --user -u kiosk-backend -f

# View display logs (live)
journalctl --user -u kiosk-display -f

# View all logs from today
journalctl --user -u kiosk-backend --since today
journalctl --user -u kiosk-display --since today
```

### Disable Services

```bash
# Disable services from auto-starting
systemctl --user disable kiosk-backend kiosk-display

# Stop and disable
systemctl --user stop kiosk-backend kiosk-display
systemctl --user disable kiosk-backend kiosk-display
```

## Configuration

### Backend Service (kiosk-backend.service)

- **User**: Runs as your user account
- **Working Directory**: `/home/ci/kiosk_frontend`
- **Port**: 5000
- **Auto-restart**: Yes (5 second delay)
- **Logs**: Available via journalctl

### Display Service (kiosk-display.service)

- **Browser**: Firefox in kiosk mode
- **URL**: http://localhost:5000
- **Display**: Uses DISPLAY=:0 (main display)
- **Auto-restart**: Yes (10 second delay)
- **Start delay**: 5 seconds (waits for backend)

## Troubleshooting

### Firefox doesn't start

1. Check if DISPLAY is correct:
   ```bash
   echo $DISPLAY
   ```

2. Update the service file if needed:
   ```bash
   nano ~/.config/systemd/user/kiosk-display.service
   # Change DISPLAY=:0 to match your display
   systemctl --user daemon-reload
   systemctl --user restart kiosk-display
   ```

### Backend fails to start

1. Check Python dependencies:
   ```bash
   pip3 install --user -r requirements.txt
   ```

2. Check if port 5000 is already in use:
   ```bash
   sudo lsof -i :5000
   ```

3. View detailed error logs:
   ```bash
   journalctl --user -u kiosk-backend -n 50
   ```

### Services don't start on boot

1. Verify services are enabled:
   ```bash
   systemctl --user is-enabled kiosk-backend kiosk-display
   ```

2. Enable lingering:
   ```bash
   sudo loginctl enable-linger $USER
   loginctl show-user $USER | grep Linger
   ```

### Close Firefox kiosk manually

If you need to close Firefox while in kiosk mode:

- **Alt + F4**: Close window
- **Ctrl + Q**: Quit Firefox
- **Ctrl + Alt + F2**: Switch to TTY2 (then use systemctl to stop service)

## Customization

### Change Firefox to Chromium

Edit `~/.config/systemd/user/kiosk-display.service`:

```ini
ExecStart=/usr/bin/chromium-browser --kiosk --noerrdialogs --disable-infobars --no-first-run --disable-session-crashed-bubble http://localhost:5000
```

Then reload and restart:
```bash
systemctl --user daemon-reload
systemctl --user restart kiosk-display
```

### Change Port

1. Edit `/home/ci/kiosk_frontend/config.json`:
   ```json
   {
     "port": 8080,
     ...
   }
   ```

2. Edit `~/.config/systemd/user/kiosk-display.service`:
   ```ini
   ExecStart=/usr/bin/firefox --kiosk --private-window http://localhost:8080
   ```

3. Reload and restart:
   ```bash
   systemctl --user daemon-reload
   systemctl --user restart kiosk-backend kiosk-display
   ```

## Auto-login Setup (Optional)

To automatically login and start the kiosk on boot:

### For systems with LightDM:

```bash
sudo nano /etc/lightdm/lightdm.conf
```

Add under `[Seat:*]`:
```ini
autologin-user=ci
autologin-user-timeout=0
```

### For systems with GDM3:

```bash
sudo nano /etc/gdm3/custom.conf
```

Add under `[daemon]`:
```ini
AutomaticLoginEnable=true
AutomaticLogin=ci
```

Then restart the display manager:
```bash
sudo systemctl restart lightdm  # or gdm3
```

## Uninstall

```bash
# Stop and disable services
systemctl --user stop kiosk-backend kiosk-display
systemctl --user disable kiosk-backend kiosk-display

# Remove service files
rm ~/.config/systemd/user/kiosk-backend.service
rm ~/.config/systemd/user/kiosk-display.service

# Reload systemd
systemctl --user daemon-reload

# Disable lingering (optional)
sudo loginctl disable-linger $USER
```

## Support

For issues or questions, check the logs first:
```bash
journalctl --user -u kiosk-backend -u kiosk-display -n 100
```
