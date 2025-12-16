#!/bin/bash

# Create persistent data directory if it doesn't exist
mkdir -p ./qnetd-data

# Run the container with proper volume mounts for data persistence
podman run -d -it \
  --name qnetd \
  -p 5403:5403 \
  -p 2222:22 \
  -v ./qnetd-data:/data:Z \
  -v /sys/fs/cgroup:/sys/fs/cgroup:ro \
  --restart=always \
  --privileged \
  --systemd=always \
localhost/debian-qnetd:v0.1

echo "Container started successfully!"
echo "Data persistence directory: ./qnetd-data"
echo "This directory contains:"
echo "  - Corosync certificates (qnetd/nssdb/)"
echo "  - SSH host keys (ssh/)"
echo ""
echo "To verify the container is running:"
echo "  podman logs qnetd"
echo "  podman exec qnetd corosync-qnetd-tool -s"
