#!/usr/bin/env bash
# Download TWRP 0.1 for the 2a from its author's release and check it against the checksum pinned
# here (the release publishes none; it is the file that was tested). Writes only on the computer,
# so it acts even during a dry run. The image is third party and is never committed to this repo.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=${WORK_ROOT:?set WORK_ROOT}
STOCK_URL=${TWRP_URL:-https://github.com/sidharthify/twrp_device_nothing_pacman/releases/download/0.1} \
  bash "$here/fetch-stock.sh" "$work/downloads/twrp-0.1" "${TWRP_SUMS:-$here/twrp-0.1.sha256}"
echo "TWRP 0.1 downloaded and verified"
