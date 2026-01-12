#!/bin/bash
# Simple test receiver (uses GDP deserialization)

PORT="${VIDEO_PORT:-8003}"

echo "Test Video Receiver (GDP)"
echo "  Listening on: tcp://0.0.0.0:${PORT}"

# Pipeline: TCP -> GDP deserialize -> decode -> display
# Note: Use nvv4l2decoder explicitly + nvvideoconvert to handle NVMM memory
#       decodebin auto-selects nvv4l2decoder but doesn't add conversion for NVMM output
gst-launch-1.0 -v \
    tcpserversrc host=0.0.0.0 port=${PORT} ! \
    gdpdepay ! \
    h264parse ! \
    nvv4l2decoder ! \
    nvvideoconvert ! \
    videoconvert ! \
    autovideosink sync=false
