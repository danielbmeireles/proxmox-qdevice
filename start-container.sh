#!/bin/bash
set -euo pipefail

DATA_DIR="${DATA_DIR:-$(pwd)/qnetd-data}"
IMAGE_TAG="${IMAGE_TAG:-debian-qnetd:v0.1}"
CONTAINER_NAME="${CONTAINER_NAME:-qnetd}"

# Create persistent data directory if it doesn't exist.
mkdir -p "${DATA_DIR}"

# Ensure the Apple container runtime service is started.
if ! container system status >/dev/null 2>&1; then
  container system start
fi

# Re-create container if an old one with the same name exists.
if container inspect "${CONTAINER_NAME}" >/dev/null 2>&1; then
  container delete --force "${CONTAINER_NAME}" >/dev/null
fi

# Run the container with persistent volume and published ports.
container run -d \
  --name "${CONTAINER_NAME}" \
  --publish 5403:5403 \
  --publish 2222:22 \
  --volume "${DATA_DIR}:/data" \
  "${IMAGE_TAG}"

echo "Container started successfully!"
echo "Container name: ${CONTAINER_NAME}"
echo "Data persistence directory: ${DATA_DIR}"
echo "This directory contains:"
echo "  - Corosync certificates (qnetd/nssdb/)"
echo "  - SSH host keys (ssh/)"
echo ""
echo "To verify the container is running:"
echo "  container logs ${CONTAINER_NAME}"
echo "  container exec ${CONTAINER_NAME} corosync-qnetd-tool -s"
