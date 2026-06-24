#!/bin/bash
set -euo pipefail

# Ensure common Homebrew/system paths are available when running via launchd.
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:${PATH:-}"

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "${PROJECT_DIR}"

# Start container services if they are not already running.
container system start >/dev/null 2>&1 || true

# Start (or re-create) qnetd container using repository defaults.
"${PROJECT_DIR}/start-container.sh"
