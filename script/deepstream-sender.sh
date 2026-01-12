#!/bin/bash
# DeepStream container wrapper for video sender (vehicle side - Jetson)
#
# Usage: OPERATOR_IP=192.168.225.71 ./deepstream-sender.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${SCRIPT_DIR}")"

# Container image for Jetson platforms
DEEPSTREAM_IMAGE="${DEEPSTREAM_IMAGE:-nvcr.io/nvidia/deepstream:8.0-samples-multiarch}"

OPERATOR_IP="${1:-${OPERATOR_IP:-192.168.225.71}}"
VIDEO_PORT="${VIDEO_PORT:-8003}"
VIDEO_DEVICE="${VIDEO_DEVICE:-/dev/video0}"

echo "Launching DeepStream container for video sender..."
echo "  Image: ${DEEPSTREAM_IMAGE}"
echo "  Target: ${OPERATOR_IP}:${VIDEO_PORT}"
echo "  Device: ${VIDEO_DEVICE}"

# Use -it only if running interactively
DOCKER_FLAGS="--rm"
[ -t 0 ] && DOCKER_FLAGS="--rm -it"

docker run ${DOCKER_FLAGS} \
    --runtime=nvidia \
    --network=host \
    --privileged \
    --ipc=host \
    -e NVIDIA_DRIVER_CAPABILITIES=all \
    -e OPERATOR_IP="${OPERATOR_IP}" \
    -e VIDEO_PORT="${VIDEO_PORT}" \
    -e VIDEO_DEVICE="${VIDEO_DEVICE}" \
    -e DISPLAY="${DISPLAY}" \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    -v "${VIDEO_DEVICE}:${VIDEO_DEVICE}" \
    -v "${SCRIPT_DIR}:/scripts:ro" \
    -w /scripts \
    "${DEEPSTREAM_IMAGE}" \
    bash -c "/scripts/gst-sender.sh"
