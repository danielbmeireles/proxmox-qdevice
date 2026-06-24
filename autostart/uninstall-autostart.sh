#!/bin/bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This script only supports macOS."
  exit 1
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "Please run as root: sudo ./autostart/uninstall-autostart.sh"
  exit 1
fi

LABEL="com.proxmox.qnetd"
PLIST_PATH="/Library/LaunchDaemons/${LABEL}.plist"

if [[ -f "${PLIST_PATH}" ]]; then
  launchctl bootout system "${PLIST_PATH}" >/dev/null 2>&1 || true
  launchctl disable "system/${LABEL}" >/dev/null 2>&1 || true
  rm -f "${PLIST_PATH}"
  echo "Removed launchd autostart job: ${LABEL}"
else
  echo "No launchd plist found at ${PLIST_PATH}"
fi
