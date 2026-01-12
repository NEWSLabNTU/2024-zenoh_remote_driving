#!/bin/bash
# GStreamer video receiver for operator side
# Receives H264 stream via TCP, decodes and displays
#
# NOTE: This script requires NVIDIA GStreamer plugins (nvv4l2decoder).
#       Run it inside a DeepStream container using deepstream-receiver.sh
#
# Usage: ./gst-receiver.sh
#        or: VIDEO_PORT=8003 ./gst-receiver.sh

PORT="${VIDEO_PORT:-8003}"

echo "GStreamer Video Receiver"
echo "  Listening on: tcp://0.0.0.0:${PORT}"

# GStreamer pipeline for x86 with NVIDIA dGPU
# - tcpserversrc: TCP server listening for incoming connection
# - tsdemux: demux MPEG-TS container
# - h264parse: parse H264 stream
# - nvv4l2decoder: hardware H264 decoding (or use avdec_h264 as fallback)
# - nvvideoconvert: GPU color space conversion
# - autovideosink: automatic video output with sync=false for low latency

# Build pipeline based on available decoders
# Priority: nvv4l2decoder (Jetson) > decodebin (auto, most flexible)

if gst-inspect-1.0 nvv4l2decoder &>/dev/null && [ -d "/proc/device-tree" ]; then
    # Jetson platform with nvv4l2decoder
    echo "Using nvv4l2decoder (Jetson hardware decode)..."
    PIPELINE="
tcpserversrc host=0.0.0.0 port=${PORT} ! \
  tsdemux ! \
  h264parse ! \
  nvv4l2decoder ! \
  nvvideoconvert ! \
  video/x-raw,format=BGRx ! \
  autovideosink sync=false
"
else
    # x86 platform with NVIDIA GPU
    # Use nvv4l2decoder explicitly + nvvideoconvert to handle NVMM memory
    # Note: decodebin selects nvv4l2decoder but doesn't add NVMM->system memory conversion
    echo "Using nvv4l2decoder + nvvideoconvert (x86 with NVIDIA GPU)..."

    # Select video sink - auto-detect if not specified
    # Note: nveglglessink causes MESA X11 SHM errors in containers, prefer autovideosink
    if [ -n "${VIDEO_SINK}" ]; then
        VIDEOSINK="${VIDEO_SINK}"
    elif gst-inspect-1.0 xvimagesink &>/dev/null; then
        VIDEOSINK="xvimagesink"
    else
        VIDEOSINK="autovideosink"
    fi
    echo "Video sink: ${VIDEOSINK}"

    PIPELINE="
tcpserversrc host=0.0.0.0 port=${PORT} ! \
  queue ! \
  tsdemux ! \
  queue ! \
  h264parse ! \
  queue ! \
  nvv4l2decoder ! \
  nvvideoconvert ! \
  videoconvert ! \
  ${VIDEOSINK} sync=false
"
fi

while true; do
    echo "Starting GStreamer pipeline..."
    gst-launch-1.0 -e ${PIPELINE}

    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 0 ]; then
        echo "GStreamer pipeline finished successfully"
        break
    else
        echo "GStreamer error (exit code: $EXIT_CODE), restarting in 1s..."
        sleep 1
    fi
done
