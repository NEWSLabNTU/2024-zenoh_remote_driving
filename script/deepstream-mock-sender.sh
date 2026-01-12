#!/bin/bash
# DeepStream container wrapper for mock video sender (local testing)
#
# Usage: ./deepstream-mock-sender.sh
#        or: OPERATOR_IP=127.0.0.1 ./deepstream-mock-sender.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${SCRIPT_DIR}")"

# Use samples image (smaller) for mock testing
DEEPSTREAM_IMAGE="${DEEPSTREAM_IMAGE:-nvcr.io/nvidia/deepstream:8.0-samples-multiarch}"

OPERATOR_IP="${1:-${OPERATOR_IP:-127.0.0.1}}"
VIDEO_PORT="${VIDEO_PORT:-8003}"
VIDEO_PATTERN="${VIDEO_PATTERN:-0}"  # 0=smpte, 1=snow, 18=ball

echo "Launching DeepStream container for mock video sender..."
echo "  Image: ${DEEPSTREAM_IMAGE}"
echo "  Target: ${OPERATOR_IP}:${VIDEO_PORT}"
echo "  Pattern: ${VIDEO_PATTERN}"

# Use -it only if running interactively
DOCKER_FLAGS="--rm"
[ -t 0 ] && DOCKER_FLAGS="--rm -it"

docker run ${DOCKER_FLAGS} \
    --gpus all \
    --runtime=nvidia \
    --network=host \
    --ipc=host \
    -e NVIDIA_DRIVER_CAPABILITIES=all \
    -e OPERATOR_IP="${OPERATOR_IP}" \
    -e VIDEO_PORT="${VIDEO_PORT}" \
    -e VIDEO_PATTERN="${VIDEO_PATTERN}" \
    -e VIDEO_WIDTH="${VIDEO_WIDTH:-1280}" \
    -e VIDEO_HEIGHT="${VIDEO_HEIGHT:-720}" \
    -e VIDEO_FRAMERATE="${VIDEO_FRAMERATE:-30}" \
    -e DISPLAY="${DISPLAY}" \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    -v "${SCRIPT_DIR}:/scripts:ro" \
    -w /scripts \
    "${DEEPSTREAM_IMAGE}" \
    bash -c "/scripts/gst-mock-sender.sh"
