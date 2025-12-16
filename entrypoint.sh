#!/bin/bash
set -e

# Directories that need persistence
QNETD_DIR="/etc/corosync/qnetd"
SSH_DIR="/etc/ssh"
PERSISTENT_QNETD="/data/qnetd"
PERSISTENT_SSH="/data/ssh"

# Ensure data directories exist
mkdir -p "${PERSISTENT_QNETD}" "${PERSISTENT_SSH}"

# Remove the default qnetd directory and create symlink to persistent storage
if [ ! -L "${QNETD_DIR}" ]; then
    echo "Setting up persistent storage symlink..."
    rm -rf "${QNETD_DIR}"
    ln -sf /data/qnetd "${QNETD_DIR}"
    echo "Linked ${QNETD_DIR} to persistent storage"
fi

# Initialize NSS database if it doesn't exist in persistent storage
if [ ! -f "${PERSISTENT_QNETD}/nssdb/cert9.db" ]; then
    echo "First run detected: Initializing NSS database..."
    mkdir -p "${PERSISTENT_QNETD}/nssdb"
    corosync-qnetd-certutil -i -c "${PERSISTENT_QNETD}/nssdb"
    chown -R coroqnetd:coroqnetd "${PERSISTENT_QNETD}"
    echo "NSS database initialized successfully"
else
    echo "Using existing NSS database from persistent storage"
fi

# Restore or generate SSH host keys
if [ -z "$(ls -A ${PERSISTENT_SSH}/ssh_host_* 2>/dev/null)" ]; then
    echo "First run detected: Generating SSH host keys..."
    ssh-keygen -A
    cp -a ${SSH_DIR}/ssh_host_* "${PERSISTENT_SSH}/"
    echo "SSH host keys generated and saved to persistent storage"
else
    echo "Restoring SSH host keys from persistent storage"
    cp -a ${PERSISTENT_SSH}/ssh_host_* "${SSH_DIR}/"
    chmod 600 ${SSH_DIR}/ssh_host_*_key
    chmod 644 ${SSH_DIR}/ssh_host_*.pub
fi

# Ensure proper permissions
chown -R coroqnetd:coroqnetd /data/qnetd
chmod 755 /data/qnetd
chmod 755 /data/qnetd/nssdb

echo "Container initialization complete"
echo "Starting systemd..."

# Start systemd
exec /sbin/init
