#!/bin/bash
podman run -d -it \
  --name qnetd \
  -p 5403:5403 \
  -p 2222:22 \
  -v ./corosync-data:/var/lib/corosync-qnetd \
  -v /sys/fs/cgroup:/sys/fs/cgroup:ro \
  --restart=always \
  --privileged \
  --systemd=always \
localhost/debian-qnetd:v0.1
