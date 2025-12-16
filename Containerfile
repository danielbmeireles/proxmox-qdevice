# syntax=docker/dockerfile:1

# Build stage
FROM debian:bookworm AS builder

# Set non-interactive frontend for debconf
ARG DEBIAN_FRONTEND=noninteractive

# Install necessary packages
RUN apt-get update && \
    apt-get dist-upgrade -qy && \
    apt-get install -qy --no-install-recommends \
        systemd \
        systemd-sysv \
        corosync-qnetd \
        openssh-server && \
    apt-get clean && \
    rm -rf \
        /var/lib/apt/lists/* \
        /var/log/alternatives.log \
        /var/log/apt/history.log \
        /var/log/apt/term.log \
        /var/log/dpkg.log \
        /tmp/* \
        /var/tmp/*

# SSH configuration: Permit root login
RUN sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config

# Security: Use build argument for password, change in production
ARG ROOT_PASSWORD=password
RUN echo "root:${ROOT_PASSWORD}" | chpasswd

# Configure permissions and ownership
RUN chmod 1777 /var/run && \
    chown -R coroqnetd:coroqnetd /etc/corosync/

# Prepare directories (NSS database will be initialized by entrypoint)
RUN mkdir -p /etc/corosync/qnetd/nssdb && \
    chown -R coroqnetd:coroqnetd /etc/corosync/qnetd

# Mask unnecessary systemd services
RUN systemctl mask -- \
        dev-hugepages.mount \
        sys-fs-fuse-connections.mount

# Remove machine IDs (regenerated on first boot)
RUN rm -f /etc/machine-id /var/lib/dbus/machine-id

# Final stage - creates smaller image
FROM debian:bookworm

# Copy filesystem from builder
COPY --from=builder / /

# Copy entrypoint script
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# Ensure NSS database directory has correct permissions
RUN mkdir -p /etc/corosync/qnetd/nssdb /data && \
    chown -R coroqnetd:coroqnetd /etc/corosync/qnetd

# Labels for better metadata
LABEL maintainer="danielbmeireles@users.noreply.github.com" \
    description="Corosync qnetd service container" \
    version="1.0"

# Container environment variable
ENV container=podman

# Graceful systemd shutdown
STOPSIGNAL SIGRTMIN+3

# Health check with interval and timeout
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD corosync-qnetd-tool -s || exit 1

# Expose qnetd port
EXPOSE 5403

# Define volume for persistent data
VOLUME ["/data"]

# Use entrypoint script for initialization
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
