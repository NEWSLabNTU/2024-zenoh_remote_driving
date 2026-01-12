#!/bin/bash
# Simple test sender without MPEG-TS (uses GDP serialization)

OPERATOR_IP="${1:-${OPERATOR_IP:-127.0.0.1}}"
PORT="${VIDEO_PORT:-8003}"
WIDTH="${VIDEO_WIDTH:-640}"
HEIGHT="${VIDEO_HEIGHT:-480}"
FRAMERATE="${VIDEO_FRAMERATE:-15}"

echo "Test Video Sender (GDP)"
echo "  Target: tcp://${OPERATOR_IP}:${PORT}"
echo "  Resolution: ${WIDTH}x${HEIGHT}@${FRAMERATE}fps"

# Simple pipeline: videotestsrc -> encode -> GDP serialize -> TCP
gst-launch-1.0 -v \
    videotestsrc pattern=0 ! \
    video/x-raw,width=${WIDTH},height=${HEIGHT},framerate=${FRAMERATE}/1 ! \
    nvvideoconvert ! \
    'video/x-raw(memory:NVMM),format=NV12' ! \
    nvv4l2h264enc bitrate=2000000 ! \
    h264parse ! \
    gdppay ! \
    tcpclientsink host=${OPERATOR_IP} port=${PORT}
