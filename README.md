# Kiosk Frontend - Vue.js & Python Flask

A modern web-based kiosk display system with a Vue.js frontend and Python Flask backend.

## Features

- 🌐 **Web-based**: Display URLs and media files in an iframe/image viewer
- 🎨 **Vue.js Frontend**: Modern, responsive UI with smooth transitions
- 🐍 **Python Backend**: Flask API for configuration management
- ⏱️ **Auto-rotation**: Configurable rotation interval
- 🎮 **Interactive Controls**: Play/pause, next/previous navigation
- 📊 **Progress Bar**: Visual indicator of rotation progress
- 🖼️ **Media Support**: Display local images alongside web URLs

## Quick Start

### 1. Install Dependencies

```bash
# Install Python dependencies
pip3 install -r requirements.txt

# Or use a virtual environment
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

### 2. Configure URLs

Edit `config.json` to set your URLs and media files:

```json
{
  "urls": [
    "https://www.example.com",
    "https://www.windy.com/-Weather-radar-radar?radar,63.429,10.445,11"
  ],
  "media": [
    "/media/image.png"
  ],
  "rotationInterval": 10000,
  "port": 5000
}
```

### 3. Add Media Files

Place your images in the `media/` directory:

```bash
cp /path/to/your/image.png media/
```

### 4. Start the Kiosk

```bash
./start_kiosk.sh
```

This will:
- Start the Python Flask backend server
- Open Chromium in kiosk mode
- Display your content with auto-rotation

## Manual Start

If you prefer to run components separately:

### Start Backend Only

```bash
python3 backend.py
```

The backend will be available at `http://localhost:5000`

### Open in Browser

Navigate to `http://localhost:5000` in any browser.

For kiosk mode:
```bash
chromium-browser --kiosk http://localhost:5000
```

## API Endpoints

The backend provides the following REST API endpoints:

- `GET /api/config` - Get current configuration
- `POST /api/config` - Update configuration
- `GET /api/urls` - Get all URLs
- `POST /api/urls` - Add a new URL
- `DELETE /api/urls/<index>` - Remove a URL
- `GET /api/media` - Get all media files
- `POST /api/interval` - Set rotation interval
- `GET /media/<filename>` - Serve media files

## Configuration

### Rotation Interval

Change the rotation interval (in milliseconds) in `config.json`:

```json
{
  "rotationInterval": 15000
}
```

Or via API:

```bash
curl -X POST http://localhost:5000/api/interval \
  -H "Content-Type: application/json" \
  -d '{"interval": 15000}'
```

### Add URLs Dynamically

```bash
curl -X POST http://localhost:5000/api/urls \
  -H "Content-Type: application/json" \
  -d '{"url": "https://news.ycombinator.com"}'
```

### Change Port

Edit `config.json`:

```json
{
  "port": 8080
}
```

## Controls

When running, hover over the bottom of the screen to reveal controls:

- **◀ Previous**: Go to previous content
- **⏸ Pause / ▶ Play**: Toggle auto-rotation
- **Next ▶**: Go to next content
- **Status**: Shows current position (e.g., "2 / 5")

## File Structure

```
kiosk_frontend/
├── backend.py              # Flask backend server
├── config.json             # Configuration file
├── requirements.txt        # Python dependencies
├── start_kiosk.sh         # Launch script
├── README.md              # This file
├── dist/
│   └── index.html         # Vue.js frontend (single-file)
└── media/                 # Media files directory
    └── image.png
```

## Comparison to Old System

### Old (Bash/Docker)
- Closes and reopens browser windows
- Complex window management with xdotool
- Docker dependencies
- Limited interactivity

### New (Vue.js/Python)
- Single browser window with iframe/image switching
- Clean, modern UI with controls
- No Docker required
- Easy to extend and customize
- API for remote management

## Troubleshooting

### Backend won't start
- Check if port 5000 is available: `netstat -tlnp | grep 5000`
- Try a different port in `config.json`

### Media not displaying
- Ensure files are in the `media/` directory
- Check file permissions: `chmod 644 media/*.png`
- Verify media paths in `config.json` start with `/media/`

### Chromium issues
- Ensure Chromium is installed: `sudo apt install chromium-browser`
- Check X11 display: `echo $DISPLAY`

## Development

To modify the frontend, edit `dist/index.html`. It's a self-contained Vue.js application using the CDN version of Vue 3.

To extend the backend, add new routes in `backend.py`.

## License

MIT
