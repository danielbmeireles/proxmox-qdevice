#!/bin/bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This script only supports macOS."
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root: sudo ./autostart/install-autostart.sh"
  exit 1
fi

LABEL="com.proxmox.qnetd"
PLIST_PATH="/Library/LaunchDaemons/${LABEL}.plist"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WRAPPER_PATH="${PROJECT_DIR}/autostart/start-proxmox-qnetd.sh"

if [[ ! -x "${WRAPPER_PATH}" ]]; then
  chmod +x "${WRAPPER_PATH}"
fi

RUN_USER="${SUDO_USER:-$(id -un)}"
if [[ "${RUN_USER}" == "root" ]]; then
  RUN_USER="$(stat -f '%Su' /dev/console 2>/dev/null || true)"
fi
if [[ -z "${RUN_USER}" || "${RUN_USER}" == "root" ]]; then
  echo "Unable to detect a non-root macOS user account for launchd job ownership."
  echo "Run as: sudo SUDO_USER=<your-user> ./autostart/install-autostart.sh"
  exit 1
fi

RUN_GROUP="$(id -gn "${RUN_USER}")"

cat > "${PLIST_PATH}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
  <dict>
    <key>Label</key>
    <string>${LABEL}</string>

    <key>ProgramArguments</key>
    <array>
      <string>${WRAPPER_PATH}</string>
    </array>

    <key>UserName</key>
    <string>${RUN_USER}</string>

    <key>GroupName</key>
    <string>${RUN_GROUP}</string>

    <key>RunAtLoad</key>
    <true/>

    <key>StandardOutPath</key>
    <string>/var/log/proxmox-qnetd.log</string>

    <key>StandardErrorPath</key>
    <string>/var/log/proxmox-qnetd.err.log</string>
  </dict>
</plist>
EOF

chown root:wheel "${PLIST_PATH}"
chmod 644 "${PLIST_PATH}"

launchctl bootout system "${PLIST_PATH}" >/dev/null 2>&1 || true
launchctl bootstrap system "${PLIST_PATH}"
launchctl enable "system/${LABEL}" >/dev/null 2>&1 || true

echo "Installed launchd autostart job: ${LABEL}"
echo "Plist: ${PLIST_PATH}"
echo "Boot logs: /var/log/proxmox-qnetd.log"
echo "Error logs: /var/log/proxmox-qnetd.err.log"
