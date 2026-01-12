#!/bin/bash
# FFmpeg video receiver for operator side
# Receives H264 stream via TCP, decodes and displays with ffplay
#
# Usage: ./ffmpeg-receiver.sh
#        or: VIDEO_PORT=8003 ./ffmpeg-receiver.sh

PORT="${VIDEO_PORT:-8003}"

# Check for display
if [ -z "$DISPLAY" ]; then
    echo "ERROR: DISPLAY not set. ffplay requires a display."
    exit 1
fi

# Allow local X11 connections
xhost +local: > /dev/null 2>&1 || true

echo "FFmpeg Video Receiver"
echo "  Listening on: tcp://0.0.0.0:${PORT}"

# ffplay options for low latency:
# -fflags nobuffer: reduce buffering
# -flags low_delay: enable low delay mode
# -framedrop: drop frames if behind
# -sync video: sync to video clock
# -probesize 32: small probe size for faster start
# -analyzeduration 0: no analysis delay

while true; do
    echo "Starting ffplay (waiting for connection on port ${PORT})..."

    ffplay -hide_banner \
        -fflags nobuffer \
        -flags low_delay \
        -probesize 32 \
        -analyzeduration 0 \
        -sync video \
        -framedrop \
        -window_title "Video Receiver" \
        -i "tcp://0.0.0.0:${PORT}?listen"

    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 0 ]; then
        echo "ffplay finished successfully"
        break
    elif [ $EXIT_CODE -eq 255 ]; then
        echo "ffplay interrupted"
        break
    else
        echo "ffplay error (exit code: $EXIT_CODE), restarting in 1s..."
        sleep 1
    fi
done
