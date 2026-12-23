#!/usr/bin/env bash
# Download the stock 2.6 archives that are missing from a folder, checking each one against a
# pinned checksum. Writes only on the computer. Uses aria2c when installed, else curl.
# Usage: fetch-stock.sh <folder> <checksum list>
set -euo pipefail
dest=${1:?folder}
sums=${2:?checksum list}
url=${STOCK_URL:-https://github.com/spike0en/nothing_archive/releases/download/Pacman_U2.6-241021-2253}

matches() { [[ -f $1 ]] && [[ $(sha256sum < "$1") == "$2  -" ]]; }

[[ -s $sums ]] || { echo "no checksums in $sums"; exit 1; }
mkdir -p "$dest"
while read -r sum name; do
  matches "$dest/$name" "$sum" && continue
  part="$dest/$name.part"
  if ! matches "$part" "$sum"; then
    echo "downloading $name"
    if command -v aria2c >/dev/null; then
      aria2c -c -x8 -s8 --file-allocation=none --console-log-level=warn --summary-interval=30 \
        -d "$dest" -o "$name.part" "$url/$name" </dev/null
    else
      curl -fL --retry 3 -C - -o "$part" "$url/$name" </dev/null
    fi
    if ! matches "$part" "$sum"; then
      rm -f "$part" "$part.aria2"
      echo "$name does not match its checksum; it was deleted, run this again"
      exit 1
    fi
  fi
  mv -f "$part" "$dest/$name"
done < "$sums"
