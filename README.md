# Proxmox Corosync QDevice Container

A containerized Corosync QDevice (qnetd) service for Proxmox cluster quorum management with full data persistence.

## Features

- **Data Persistence**: All certificates, configurations, and SSH keys are preserved across container restarts
- **Automatic Initialization**: First-run setup of NSS database and SSH keys
- **Health Checks**: Built-in health monitoring for the qnetd service
- **Systemd Integration**: Full systemd support for service management
- **SSH Access**: Remote administration via SSH on port 2222

## Data Persistence

The container persists critical data in the `/data` volume:

```
qnetd-data/
├── qnetd/
│   └── nssdb/          # Corosync certificates and NSS database
│       ├── cert9.db
│       ├── key4.db
│       └── pkcs11.txt
└── ssh/                # SSH host keys
    ├── ssh_host_rsa_key
    ├── ssh_host_rsa_key.pub
    ├── ssh_host_ecdsa_key
    ├── ssh_host_ecdsa_key.pub
    ├── ssh_host_ed25519_key
    └── ssh_host_ed25519_key.pub
```

### Why Data Persistence Matters

Without persistence, every time the container restarts:
- **Certificates are regenerated**: Proxmox nodes would need to be reconfigured
- **SSH host keys change**: SSH clients would show security warnings
- **Cluster configuration is lost**: All qdevice setup needs to be redone

With persistence, the container maintains its identity and configuration across restarts, updates, and migrations.

## Quick Start

### 1. Build the Container Image

```bash
./build-container.sh
```

This builds the image with tag `debian-qnetd:v0.1`. You can customize the root password by editing the build script.

### 2. Start the Container

```bash
./start-container.sh
```

This will:
- Create a `qnetd-data` directory in the current path
- Start the container with proper volume mounts
- Initialize the NSS database (first run only)
- Generate SSH host keys (first run only)

### 3. Verify the Service

Check if the qnetd service is running:

```bash
podman exec qnetd corosync-qnetd-tool -s
```

View container logs:

```bash
podman logs qnetd
```

## Configuration

### Proxmox Cluster Setup

Once the container is running, configure your Proxmox cluster to use the qdevice:

1. On your Proxmox nodes, install the qdevice client:
```bash
apt update && apt install corosync-qdevice
```

2. On one Proxmox node, add the qdevice to the cluster:
```bash
pvecm qdevice setup <QNETD_IP>
```

Replace `<QNETD_IP>` with the IP address of your container host.

### SSH Access

SSH is available on port 2222:

```bash
ssh root@<CONTAINER_HOST> -p 2222
```

Default password is set in [build-container.sh](build-container.sh) (default: `abc1234`). Change this for production use.

## Container Management

### Stop the Container

```bash
podman stop qnetd
```

### Start the Existing Container

```bash
podman start qnetd
```

### Remove the Container

```bash
podman rm -f qnetd
```

**Note**: The `qnetd-data` directory is preserved even after container removal. To completely reset, delete this directory.

### Backup Your Data

To backup your qdevice configuration and certificates:

```bash
tar -czf qnetd-backup-$(date +%Y%m%d).tar.gz qnetd-data/
```

### Restore from Backup

```bash
tar -xzf qnetd-backup-YYYYMMDD.tar.gz
./start-container.sh
```

## Docker Compose (Alternative)

If you prefer using Docker Compose or Podman Compose:

```yaml
services:
  qnetd:
    build: .
    container_name: qnetd
    ports:
      - "5403:5403"
      - "2222:22"
    volumes:
      - ./qnetd-data:/data:Z
      - /sys/fs/cgroup:/sys/fs/cgroup:ro
    privileged: true
    restart: always
    healthcheck:
      test: ["CMD", "corosync-qnetd-tool", "-s"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 5s
```

Save as `docker-compose.yml` and run:

```bash
podman-compose up -d
```

## Troubleshooting

### Container won't start

Check logs for errors:
```bash
podman logs qnetd
```

### NSS database errors

If you see NSS database errors, the initialization may have failed. Remove the container and data directory, then start fresh:

```bash
podman rm -f qnetd
rm -rf qnetd-data
./start-container.sh
```

### SSH connection refused

Ensure the container is fully started (systemd takes a few seconds to initialize):

```bash
podman exec qnetd systemctl status sshd
```

### Proxmox can't connect to qnetd

1. Check firewall rules on the container host (port 5403 must be open)
2. Verify the qnetd service is listening:
```bash
podman exec qnetd ss -tlnp | grep 5403
```

## Security Considerations

1. **Change the default root password** in [build-container.sh](build-container.sh)
2. **Restrict SSH access** using firewall rules or disable SSH if not needed
3. **Backup the qnetd-data directory** regularly and securely
4. **Use SELinux context** (`:Z` flag) for proper volume permissions
5. **Keep the container image updated** by rebuilding regularly

## Technical Details

- **Base Image**: Debian Bookworm
- **Services**: corosync-qnetd, openssh-server
- **Init System**: systemd
- **Ports**: 5403 (qnetd), 22 (SSH)
- **Volume**: `/data` (mapped to `./qnetd-data`)

## License

This project is provided as-is for use with Proxmox clusters.

## Contributing

Contributions are welcome! Please ensure any changes maintain data persistence functionality.
