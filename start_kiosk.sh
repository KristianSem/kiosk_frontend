#!/bin/bash
# Kiosk Frontend Launcher
# Starts the Python backend and opens Chromium in kiosk mode

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

# Configuration
BACKEND_PORT=5000
KIOSK_URL="http://localhost:${BACKEND_PORT}"

# Set DISPLAY if not already set
if [ -z "$DISPLAY" ]; then
    export DISPLAY=:0
    echo "DISPLAY not set, using :0"
fi

# Function to cleanup on exit
cleanup() {
    echo "Shutting down kiosk..."
    if [ ! -z "$BACKEND_PID" ]; then
        kill $BACKEND_PID 2>/dev/null
    fi
    if [ ! -z "$CHROMIUM_PID" ]; then
        kill $CHROMIUM_PID 2>/dev/null
    fi
    exit 0
}

trap cleanup SIGINT SIGTERM

# Start the Python backend
echo "Starting backend server..."
cd "$SCRIPT_DIR"
python3 backend.py &
BACKEND_PID=$!

# Wait for backend to start
echo "Waiting for backend to start..."
sleep 3

# Check if backend is running
if ! kill -0 $BACKEND_PID 2>/dev/null; then
    echo "ERROR: Backend failed to start!"
    exit 1
fi

echo "Backend started successfully (PID: $BACKEND_PID)"

# Start browser in kiosk mode (try chromium first, fall back to firefox)
echo "Starting browser in kiosk mode..."
if command -v chromium-browser &> /dev/null; then
    chromium-browser --kiosk \
        --noerrdialogs \
        --disable-session-crashed-bubble \
        --disable-infobars \
        --no-first-run \
        --disable-features=TranslateUI \
        --disable-pinch \
        --overscroll-history-navigation=0 \
        "$KIOSK_URL" &
    CHROMIUM_PID=$!
elif command -v chromium &> /dev/null; then
    chromium --kiosk \
        --noerrdialogs \
        --disable-session-crashed-bubble \
        --disable-infobars \
        --no-first-run \
        --disable-features=TranslateUI \
        --disable-pinch \
        --overscroll-history-navigation=0 \
        "$KIOSK_URL" &
    CHROMIUM_PID=$!
elif command -v firefox &> /dev/null; then
    firefox --kiosk "$KIOSK_URL" &
    CHROMIUM_PID=$!
else
    echo "ERROR: No suitable browser found (chromium-browser, chromium, or firefox)"
    exit 1
fi

echo "Kiosk started! (Chromium PID: $CHROMIUM_PID)"
echo "Press Ctrl+C to stop..."

# Wait for processes
wait
