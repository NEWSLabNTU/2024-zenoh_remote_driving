#!/bin/bash
# DeepStream container wrapper for video receiver (operator side - x86)
#
# Usage: ./deepstream-receiver.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "${SCRIPT_DIR}")"

# Container image for x86 with dGPU
DEEPSTREAM_IMAGE="${DEEPSTREAM_IMAGE:-nvcr.io/nvidia/deepstream:8.0-triton-multiarch}"

VIDEO_PORT="${VIDEO_PORT:-8003}"

echo "Launching DeepStream container for video receiver..."
echo "  Image: ${DEEPSTREAM_IMAGE}"
echo "  Listen port: ${VIDEO_PORT}"

# Allow X11 connections from container
xhost +local:docker 2>/dev/null || true

# Use -it only if running interactively
DOCKER_FLAGS="--rm"
[ -t 0 ] && DOCKER_FLAGS="--rm -it"

docker run ${DOCKER_FLAGS} \
    --gpus all \
    --runtime=nvidia \
    --network=host \
    --privileged \
    --ipc=host \
    -e NVIDIA_DRIVER_CAPABILITIES=all \
    -e __GLX_VENDOR_LIBRARY_NAME=mesa \
    -e VIDEO_PORT="${VIDEO_PORT}" \
    -e VIDEO_SINK="${VIDEO_SINK}" \
    -e DISPLAY="${DISPLAY}" \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    -v "${SCRIPT_DIR}:/scripts:ro" \
    -w /scripts \
    "${DEEPSTREAM_IMAGE}" \
    bash -c "/scripts/gst-receiver.sh"
