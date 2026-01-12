#!/bin/bash
# GStreamer video sender for vehicle side
# Captures from camera, encodes with H264, streams via TCP
#
# NOTE: This script requires NVIDIA GStreamer plugins (nvv4l2h264enc).
#       Run it inside a DeepStream container using deepstream-sender.sh
#
# Usage: OPERATOR_IP=192.168.225.71 ./gst-sender.sh
#        or: ./gst-sender.sh 192.168.225.71

OPERATOR_IP="${1:-${OPERATOR_IP:-192.168.225.71}}"
PORT="${VIDEO_PORT:-8003}"
DEVICE="${VIDEO_DEVICE:-/dev/video0}"
WIDTH="${VIDEO_WIDTH:-1920}"
HEIGHT="${VIDEO_HEIGHT:-1080}"
FRAMERATE="${VIDEO_FRAMERATE:-30}"
BITRATE="${VIDEO_BITRATE:-8000000}"

echo "GStreamer Video Sender"
echo "  Target: tcp://${OPERATOR_IP}:${PORT}"
echo "  Device: ${DEVICE} @ ${WIDTH}x${HEIGHT}@${FRAMERATE}fps"
echo "  Bitrate: ${BITRATE}"

# GStreamer pipeline for Jetson (AGX Orin) with nvv4l2 elements
# - v4l2src: capture from USB camera (MJPEG input)
# - nvv4l2decoder: hardware decode MJPEG
# - nvvideoconvert: GPU color space conversion
# - clockoverlay: add timestamp (similar to ffmpeg drawtext)
# - nvv4l2h264enc: hardware H264 encoding with low-latency settings
# - mpegtsmux: MPEG-TS container (same as ffmpeg -f mpegts)
# - tcpclientsink: TCP client connecting to operator

PIPELINE="
v4l2src device=${DEVICE} ! \
  image/jpeg,width=${WIDTH},height=${HEIGHT},framerate=${FRAMERATE}/1 ! \
  nvv4l2decoder mjpeg=1 ! \
  nvvideoconvert ! \
  video/x-raw(memory:NVMM),format=NV12 ! \
  clockoverlay time-format=\"%Y-%m-%d %H:%M:%S\" shaded-background=true ! \
  nvvideoconvert ! \
  video/x-raw(memory:NVMM),format=NV12 ! \
  nvv4l2h264enc \
    maxperf-enable=true \
    bitrate=${BITRATE} \
    insert-sps-pps=true \
    iframeinterval=${FRAMERATE} \
    preset-level=1 \
    control-rate=1 ! \
  h264parse ! \
  mpegtsmux ! \
  tcpclientsink host=${OPERATOR_IP} port=${PORT}
"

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
