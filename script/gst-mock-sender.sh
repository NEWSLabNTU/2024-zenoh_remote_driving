#!/bin/bash
# GStreamer mock video sender for local testing
# Generates test pattern video, encodes with H264, streams via TCP
#
# NOTE: This script requires NVIDIA GStreamer plugins (nvv4l2h264enc).
#       Run it inside a DeepStream container using deepstream-mock-sender.sh
#
# Usage: OPERATOR_IP=127.0.0.1 ./gst-mock-sender.sh
#        or: ./gst-mock-sender.sh 127.0.0.1

OPERATOR_IP="${1:-${OPERATOR_IP:-127.0.0.1}}"
PORT="${VIDEO_PORT:-8003}"
WIDTH="${VIDEO_WIDTH:-1280}"
HEIGHT="${VIDEO_HEIGHT:-720}"
FRAMERATE="${VIDEO_FRAMERATE:-30}"
BITRATE="${VIDEO_BITRATE:-4000000}"
PATTERN="${VIDEO_PATTERN:-0}"  # 0=smpte, 1=snow, 18=ball, etc.

echo "GStreamer Mock Video Sender"
echo "  Target: tcp://${OPERATOR_IP}:${PORT}"
echo "  Resolution: ${WIDTH}x${HEIGHT}@${FRAMERATE}fps"
echo "  Bitrate: ${BITRATE}"
echo "  Pattern: ${PATTERN} (0=smpte, 1=snow, 18=ball)"

# Check if we're in DeepStream container (has nvv4l2h264enc)
# Note: nvv4l2h264enc has different properties on Jetson vs x86
if gst-inspect-1.0 nvv4l2h264enc &>/dev/null; then
    echo "Using NVIDIA hardware encoder..."
    # Use minimal cross-platform compatible properties
    # Jetson has: maxperf-enable, preset-level, control-rate
    # x86 has: preset-id, maxbitrate
    ENCODER="nvvideoconvert ! video/x-raw(memory:NVMM),format=NV12 ! \
      nvv4l2h264enc bitrate=${BITRATE} insert-sps-pps=true iframeinterval=${FRAMERATE}"
elif gst-inspect-1.0 x264enc &>/dev/null; then
    echo "Using x264 software encoder..."
    ENCODER="videoconvert ! x264enc tune=zerolatency bitrate=$((BITRATE/1000)) speed-preset=ultrafast key-int-max=${FRAMERATE}"
elif gst-inspect-1.0 openh264enc &>/dev/null; then
    echo "Using OpenH264 software encoder..."
    ENCODER="videoconvert ! openh264enc bitrate=${BITRATE} complexity=low"
else
    echo "ERROR: No H264 encoder found (tried nvv4l2h264enc, x264enc, openh264enc)"
    exit 1
fi

# Check if clockoverlay is available (optional timestamp overlay)
if gst-inspect-1.0 clockoverlay &>/dev/null; then
    OVERLAY="clockoverlay time-format=\"%Y-%m-%d %H:%M:%S\" shaded-background=true font-desc=\"Sans 24\" !"
    echo "Clock overlay: enabled"
else
    OVERLAY=""
    echo "Clock overlay: disabled (element not available)"
fi

# GStreamer pipeline with test source
# - videotestsrc: generates test pattern (smpte bars, etc.)
# - clockoverlay: add timestamp overlay (optional)
# - H264 encoding (hardware or software)
# - mpegtsmux: MPEG-TS container
# - tcpclientsink: TCP client connecting to receiver

PIPELINE="
videotestsrc pattern=${PATTERN} ! \
  video/x-raw,width=${WIDTH},height=${HEIGHT},framerate=${FRAMERATE}/1 ! \
  ${OVERLAY} \
  ${ENCODER} ! \
  h264parse ! \
  mpegtsmux ! \
  tcpclientsink host=${OPERATOR_IP} port=${PORT}
"

while true; do
    echo "Starting GStreamer pipeline..."
    echo "Pipeline: videotestsrc -> clockoverlay -> h264enc -> mpegtsmux -> tcp://${OPERATOR_IP}:${PORT}"
    gst-launch-1.0 -e ${PIPELINE}

    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 0 ]; then
        echo "GStreamer pipeline finished successfully"
        break
    else
        echo "GStreamer error (exit code: $EXIT_CODE), restarting in 2s..."
        sleep 2
    fi
done
