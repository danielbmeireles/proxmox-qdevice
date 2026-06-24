# Proxmox Corosync QDevice Container

A containerized Corosync QDevice (qnetd) service for Proxmox cluster quorum management with full data persistence.

## Features

- **Data Persistence**: All certificates, configurations, and SSH keys are preserved across container restarts
- **Automatic Initialization**: First-run setup of NSS database and SSH keys
- **Health Checks**: Built-in health monitoring for the qnetd service
- **Apple Container Compatible**: Runs with the `container` CLI from apple/container
- **SSH Access**: Remote administration via SSH on port 2222

## Requirements

- Apple silicon Mac
- macOS 26+
- `container` installed from [apple/container](https://github.com/apple/container)

Start the runtime service once after install:

```bash
container system start
```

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

This builds the image with tag `debian-qnetd:v0.1`.

Optional overrides:

```bash
ROOT_PASSWORD='change-me' IMAGE_TAG='debian-qnetd:v0.2' ./build-container.sh
```

### 2. Start the Container

```bash
./start-container.sh
```

This will:
- Create a `qnetd-data` directory in the current path
- Ensure `container system` is running
- Start the container with proper volume mounts
- Initialize the NSS database (first run only)
- Generate SSH host keys (first run only)

Optional overrides:

```bash
CONTAINER_NAME='qnetd' DATA_DIR="$(pwd)/qnetd-data" IMAGE_TAG='debian-qnetd:v0.1' ./start-container.sh
```

### 3. Verify the Service

Check if the qnetd service is running:

```bash
container exec qnetd corosync-qnetd-tool -s
```

View container logs:

```bash
container logs qnetd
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
container stop qnetd
```

### Start the Existing Container

```bash
container start qnetd
```

### Remove the Container

```bash
container delete --force qnetd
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

## Autostart on macOS Boot (launchd)

This repository includes helper scripts to automatically start qnetd when macOS boots.

### Install autostart

```bash
sudo ./autostart/install-autostart.sh
```

This installs a LaunchDaemon at `/Library/LaunchDaemons/com.proxmox.qnetd.plist`.

### Check status

```bash
sudo launchctl print system/com.proxmox.qnetd
```

### View autostart logs

```bash
sudo tail -n 100 /var/log/proxmox-qnetd.log
sudo tail -n 100 /var/log/proxmox-qnetd.err.log
```

### Remove autostart

```bash
sudo ./autostart/uninstall-autostart.sh
```

## Troubleshooting

### Container won't start

Check logs for errors:
```bash
container logs qnetd
```

Check runtime service status:

```bash
container system status
```

Check launchd job status (if autostart is enabled):

```bash
sudo launchctl print system/com.proxmox.qnetd
```

### NSS database errors

If you see NSS database errors, the initialization may have failed. Remove the container and data directory, then start fresh:

```bash
container delete --force qnetd
rm -rf qnetd-data
./start-container.sh
```

### SSH connection refused

Ensure the container is fully started and check SSH logs:

```bash
container logs qnetd
```

### Proxmox can't connect to qnetd

1. Check firewall rules on the container host (port 5403 must be open)
2. Verify the qnetd service is listening:
```bash
container exec qnetd ss -tlnp | grep 5403
```

## Security Considerations

1. **Change the default root password** in [build-container.sh](build-container.sh)
2. **Restrict SSH access** using firewall rules or disable SSH if not needed
3. **Backup the qnetd-data directory** regularly and securely
4. **Keep the container image updated** by rebuilding regularly

## Technical Details

- **Base Image**: Debian Bookworm
- **Services**: corosync-qnetd, openssh-server
- **Startup Model**: entrypoint supervises qnetd and sshd directly
- **Ports**: 5403 (qnetd), 22 (SSH)
- **Volume**: `/data` (mapped to `./qnetd-data`)

## License

This project is provided as-is for use with Proxmox clusters.

## Contributing

Contributions are welcome! Please ensure any changes maintain data persistence functionality.
