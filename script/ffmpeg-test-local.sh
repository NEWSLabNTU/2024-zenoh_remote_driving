#!/bin/bash
# Local test script for FFmpeg video streaming with mock sender
#
# Usage: ./ffmpeg-test-local.sh
#
# Press Ctrl+C to stop.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Export environment for local testing
export OPERATOR_IP=127.0.0.1
export VIDEO_PORT="${VIDEO_PORT:-8003}"
export VIDEO_PATTERN="${VIDEO_PATTERN:-testsrc2}"
export VIDEO_WIDTH="${VIDEO_WIDTH:-1280}"
export VIDEO_HEIGHT="${VIDEO_HEIGHT:-720}"
export VIDEO_FRAMERATE="${VIDEO_FRAMERATE:-30}"

echo "=== Local FFmpeg Video Streaming Test ==="
echo "  Target: localhost:${VIDEO_PORT}"
echo "  Resolution: ${VIDEO_WIDTH}x${VIDEO_HEIGHT}@${VIDEO_FRAMERATE}fps"
echo "  Pattern: ${VIDEO_PATTERN}"
echo ""

# Check display
if [ -z "$DISPLAY" ]; then
    echo "ERROR: DISPLAY not set. Run from a graphical terminal."
    exit 1
fi

# Allow local X11 connections
xhost +local: > /dev/null 2>&1 || true

echo "Press Ctrl+C to stop."
echo ""

# Cleanup function
cleanup() {
    echo ""
    echo "Stopping..."
    pkill -P $$ 2>/dev/null
    wait 2>/dev/null
    exit 0
}
trap cleanup INT TERM

# Start receiver in background
"${SCRIPT_DIR}/ffmpeg-receiver.sh" &
RECV_PID=$!

sleep 2

# Start sender in background
"${SCRIPT_DIR}/ffmpeg-mock-sender.sh" &
SEND_PID=$!

# Wait for either to exit
wait
