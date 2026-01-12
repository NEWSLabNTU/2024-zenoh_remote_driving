#!/bin/bash
# FFmpeg video sender for vehicle side
# Captures from camera, encodes with NVENC H264, streams via TCP
#
# Requires: FFmpeg with NVENC support (h264_nvenc)
#
# Usage: OPERATOR_IP=192.168.225.71 ./ffmpeg-sender.sh
#        or: ./ffmpeg-sender.sh 192.168.225.71

OPERATOR_IP="${1:-${OPERATOR_IP:-192.168.225.71}}"
PORT="${VIDEO_PORT:-8003}"
DEVICE="${VIDEO_DEVICE:-/dev/video0}"
WIDTH="${VIDEO_WIDTH:-1920}"
HEIGHT="${VIDEO_HEIGHT:-1080}"
FRAMERATE="${VIDEO_FRAMERATE:-30}"
BITRATE="${VIDEO_BITRATE:-8M}"

echo "FFmpeg Video Sender (NVENC)"
echo "  Target: tcp://${OPERATOR_IP}:${PORT}"
echo "  Device: ${DEVICE} @ ${WIDTH}x${HEIGHT}@${FRAMERATE}fps"
echo "  Bitrate: ${BITRATE}"

# Check for NVENC support
if ! ffmpeg -hide_banner -encoders 2>/dev/null | grep -q h264_nvenc; then
    echo "ERROR: h264_nvenc not available. Install FFmpeg with NVENC support."
    exit 1
fi

# FFmpeg pipeline:
# - Input: V4L2 camera (MJPEG for high resolution USB cameras)
# - Decode: mjpeg_cuvid (GPU) or default (CPU)
# - Encode: h264_nvenc with low-latency settings
# - Output: MPEG-TS over TCP

while true; do
    echo "Starting FFmpeg pipeline..."

    ffmpeg -hide_banner -y \
        -hwaccel cuda -hwaccel_output_format cuda \
        -f v4l2 -input_format mjpeg -framerate "${FRAMERATE}" -video_size "${WIDTH}x${HEIGHT}" -i "${DEVICE}" \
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
        -vf "drawtext=fontfile=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf:text='%{localtime}':fontcolor=white:fontsize=24:box=1:boxcolor=black@0.5:x=10:y=10" \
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
