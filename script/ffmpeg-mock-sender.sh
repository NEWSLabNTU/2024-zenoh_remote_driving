#!/bin/bash
# FFmpeg mock video sender for local testing
# Generates test pattern, encodes with NVENC H264, streams via TCP
#
# Requires: FFmpeg with NVENC support (h264_nvenc)
#
# Usage: OPERATOR_IP=127.0.0.1 ./ffmpeg-mock-sender.sh
#        or: ./ffmpeg-mock-sender.sh 127.0.0.1

OPERATOR_IP="${1:-${OPERATOR_IP:-127.0.0.1}}"
PORT="${VIDEO_PORT:-8003}"
WIDTH="${VIDEO_WIDTH:-1280}"
HEIGHT="${VIDEO_HEIGHT:-720}"
FRAMERATE="${VIDEO_FRAMERATE:-30}"
BITRATE="${VIDEO_BITRATE:-4M}"
PATTERN="${VIDEO_PATTERN:-testsrc2}"  # testsrc, testsrc2, smptebars, color

echo "FFmpeg Mock Video Sender (NVENC)"
echo "  Target: tcp://${OPERATOR_IP}:${PORT}"
echo "  Resolution: ${WIDTH}x${HEIGHT}@${FRAMERATE}fps"
echo "  Bitrate: ${BITRATE}"
echo "  Pattern: ${PATTERN}"

# Check for NVENC support
if ! ffmpeg -hide_banner -encoders 2>/dev/null | grep -q h264_nvenc; then
    echo "ERROR: h264_nvenc not available. Install FFmpeg with NVENC support."
    exit 1
fi

# FFmpeg pipeline:
# - Input: lavfi test source with timestamp overlay
# - Encode: h264_nvenc with low-latency settings
# - Output: MPEG-TS over TCP

while true; do
    echo "Starting FFmpeg pipeline..."

    ffmpeg -hide_banner -y \
        -re \
        -f lavfi -i "${PATTERN}=size=${WIDTH}x${HEIGHT}:rate=${FRAMERATE}" \
        -vf "drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='%{localtime}':fontcolor=white:fontsize=24:box=1:boxcolor=black@0.5:x=10:y=10" \
        -c:v h264_nvenc \
        -preset p1 \
        -tune ll \
        -rc cbr \
        -b:v "${BITRATE}" \
        -maxrate "${BITRATE}" \
        -bufsize "${BITRATE}" \
        -g "${FRAMERATE}" \
        -bf 0 \
        -flags +low_delay \
        -fflags nobuffer \
        -f mpegts "tcp://${OPERATOR_IP}:${PORT}"

    EXIT_CODE=$?
    if [ $EXIT_CODE -eq 0 ]; then
        echo "FFmpeg finished successfully"
        break
    elif [ $EXIT_CODE -eq 255 ]; then
        echo "FFmpeg interrupted"
        break
    else
        echo "FFmpeg error (exit code: $EXIT_CODE), restarting in 1s..."
        sleep 1
    fi
done
