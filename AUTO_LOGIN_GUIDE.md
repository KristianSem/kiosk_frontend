# Ubuntu Desktop Auto-Login Setup Guide

This guide explains how to enable automatic login on Ubuntu Desktop so your kiosk can start automatically when the PC boots.

## Overview

Auto-login allows your Ubuntu system to bypass the login screen and automatically log in to your user account on startup. This is essential for a kiosk setup that should run unattended.

## Prerequisites

- Ubuntu Desktop (tested on Ubuntu 20.04, 22.04, 24.04)
- User account with the kiosk services already set up
- Root/sudo access

## Method 1: Using System Settings (Recommended)

### For Ubuntu 20.04 and later (GNOME)

1. **Open Settings**
   - Click the top-right corner of your screen
   - Select "Settings" from the dropdown menu

2. **Navigate to Users**
   - In the Settings window, click on "Users" in the left sidebar
   - You may need to unlock settings by clicking "Unlock" button
   - Enter your password when prompted

3. **Enable Automatic Login**
   - Find the "Automatic Login" option
   - Toggle the switch to **ON**
   - Close the Settings window

4. **Verify**
   - Reboot your system: `sudo reboot`
   - The system should automatically log in without asking for a password

## Method 2: GDM3 Configuration (Manual)

### For Ubuntu with GDM3 Display Manager

1. **Edit GDM3 Configuration**
   ```bash
   sudo nano /etc/gdm3/custom.conf
   ```

2. **Add Auto-Login Settings**
   
   Find the `[daemon]` section and add (or uncomment) these lines:
   ```ini
   [daemon]
   AutomaticLoginEnable=true
   AutomaticLogin=YOUR_USERNAME
   ```
   
   Replace `YOUR_USERNAME` with your actual username (e.g., `ci`)

3. **Save and Exit**
   - Press `Ctrl+O` to save
   - Press `Enter` to confirm
   - Press `Ctrl+X` to exit

4. **Restart GDM3**
   ```bash
   sudo systemctl restart gdm3
   ```
   
   **Note:** This will close your current session!

5. **Or Reboot**
   ```bash
   sudo reboot
   ```

### Example Configuration

```ini
# /etc/gdm3/custom.conf
[daemon]
# Enable automatic login for user 'ci'
AutomaticLoginEnable=true
AutomaticLogin=ci

# Uncomment the line below to turn on debugging
# More verbose logs can be found in /var/log/gdm3/
#Enable=true

[security]

[xdmcp]

[chooser]

[debug]
```

## Method 3: LightDM Configuration (Alternative)

### For Ubuntu with LightDM Display Manager

Some Ubuntu variants (like Xubuntu, Lubuntu) use LightDM instead of GDM3.

1. **Check if LightDM is installed**
   ```bash
   systemctl status lightdm
   ```

2. **Edit LightDM Configuration**
   ```bash
   sudo nano /etc/lightdm/lightdm.conf
   ```

3. **Add Auto-Login Settings**
   
   Find the `[Seat:*]` section and add:
   ```ini
   [Seat:*]
   autologin-user=YOUR_USERNAME
   autologin-user-timeout=0
   ```
   
   Replace `YOUR_USERNAME` with your actual username

4. **Save and Restart**
   ```bash
   sudo systemctl restart lightdm
   ```
   
   Or reboot:
   ```bash
   sudo reboot
   ```

## Verification

After configuring auto-login and rebooting:

1. **System boots up**
2. **Automatically logs in** (no password prompt)
3. **Kiosk services start automatically** (if set up with `setup_kiosk_startup.sh`)
4. **Firefox opens in fullscreen** showing your kiosk interface

## Troubleshooting

### Auto-login doesn't work

1. **Check your display manager**
   ```bash
   systemctl status gdm3
   # or
   systemctl status lightdm
   ```

2. **Verify configuration file syntax**
   ```bash
   # For GDM3
   cat /etc/gdm3/custom.conf
   
   # For LightDM
   cat /etc/lightdm/lightdm.conf
   ```

3. **Check system logs**
   ```bash
   journalctl -xe | grep -i gdm
   # or
   journalctl -xe | grep -i lightdm
   ```

### Kiosk doesn't start after auto-login

1. **Check if lingering is enabled**
   ```bash
   loginctl show-user $USER | grep Linger
   ```
   
   Should show: `Linger=yes`
   
   If not:
   ```bash
   sudo loginctl enable-linger $USER
   ```

2. **Check service status**
   ```bash
   systemctl --user status kiosk-backend
   systemctl --user status kiosk-display
   ```

3. **Check if services are enabled**
   ```bash
   systemctl --user is-enabled kiosk-backend
   systemctl --user is-enabled kiosk-display
   ```
   
   Both should show: `enabled`

4. **View service logs**
   ```bash
   journalctl --user -u kiosk-backend -n 50
   journalctl --user -u kiosk-display -n 50
   ```

### Firefox doesn't appear

1. **Check DISPLAY variable**
   
   The service uses `DISPLAY=:0` by default. To verify your display:
   ```bash
   echo $DISPLAY
   ```

2. **Update service if needed**
   ```bash
   nano ~/.config/systemd/user/kiosk-display.service
   ```
   
   Change `DISPLAY=:0` to match your display (e.g., `DISPLAY=:1`)
   
   Then reload:
   ```bash
   systemctl --user daemon-reload
   systemctl --user restart kiosk-display
   ```

3. **Check XAUTHORITY**
   
   Ensure the path in the service file is correct:
   ```bash
   ls ~/.Xauthority
   ```

## Security Considerations

**Important:** Auto-login disables password protection at boot.

- Anyone with physical access can use the system
- Suitable for dedicated kiosk systems in controlled environments
- Not recommended for systems with sensitive data
- Consider enabling screen lock after inactivity if needed

## Disable Auto-Login

If you need to disable auto-login:

### GDM3
```bash
sudo nano /etc/gdm3/custom.conf
```

Comment out or remove:
```ini
# AutomaticLoginEnable=true
# AutomaticLogin=YOUR_USERNAME
```

### LightDM
```bash
sudo nano /etc/lightdm/lightdm.conf
```

Comment out or remove:
```ini
# autologin-user=YOUR_USERNAME
# autologin-user-timeout=0
```

Then restart the display manager or reboot.

## Additional Configuration

### Disable Screen Lock

To prevent the screen from locking after inactivity:

```bash
# Open settings
gnome-control-center

# Navigate to: Privacy → Screen Lock
# - Turn off "Automatic Screen Lock"
# - Set "Blank Screen Delay" to "Never"
```

Or via command line:
```bash
gsettings set org.gnome.desktop.screensaver lock-enabled false
gsettings set org.gnome.desktop.session idle-delay 0
```

### Disable Sleep/Suspend

To prevent the system from sleeping:

```bash
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

To re-enable:
```bash
sudo systemctl unmask sleep.target suspend.target hibernate.target hybrid-sleep.target
```

## Complete Kiosk Setup Checklist

- [ ] Install kiosk services (`./setup_kiosk_startup.sh`)
- [ ] Enable auto-login (this guide)
- [ ] Disable screen lock
- [ ] Disable sleep/suspend
- [ ] Test by rebooting system
- [ ] Verify kiosk starts automatically
- [ ] Configure physical security for the system

## Summary

Once auto-login is configured and the kiosk services are set up, your Ubuntu system will:

1. Boot up automatically
2. Log in without requiring a password
3. Start the kiosk backend server
4. Launch Firefox in fullscreen kiosk mode
5. Display your kiosk interface

This creates a fully automated, unattended kiosk system perfect for digital signage, information displays, or dedicated application terminals.

## Support

If you encounter issues:

1. Check the troubleshooting section above
2. Review system logs: `journalctl -xe`
3. Check service logs: `journalctl --user -u kiosk-backend -u kiosk-display -n 100`
4. Verify all configuration files are correct
5. Test services manually before rebooting
