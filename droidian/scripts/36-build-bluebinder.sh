#!/usr/bin/env bash
# 36-build-bluebinder.sh — rebuild bluebinder with ../../common/patches/bluebinder-sync-train.patch.
# Without it the 2a's Bluetooth controller never comes up: it rejects one start-up command.
# Output: $WORK_ROOT/bluetooth/bluebinder. Default dry-run. DRY_RUN=0 to act.
source "$(dirname "$0")/lib.sh"
banner_dry_run
engine="${BLUEBINDER_ENGINE:-$CONTAINER_ENGINE}"
need "$engine"
out="$WORK_ROOT/bluetooth"
run rm -rf "$out"
run mkdir -p "$out"

# Droidian's bluebinder at the commit its 1.0.17 package is built from, against Droidian's libraries.
read -r -d '' BUILD <<'EOS' || true
set -e
export DEBIAN_FRONTEND=noninteractive
cp /keys/droidian.gpg /etc/apt/trusted.gpg.d/
echo "deb http://releases.droidian.org/snapshots/current/ rolling main" > /etc/apt/sources.list.d/droidian.list
printf 'Package: *\nPin: origin releases.droidian.org\nPin-Priority: 100\n' > /etc/apt/preferences.d/droidian
apt-get update -qq
apt-get install -y -qq --no-install-recommends ca-certificates git gcc libc6-dev make pkg-config \
  libgbinder-dev libglibutil-dev libglib2.0-dev libbluetooth-dev libsystemd-dev >/dev/null
git clone -q https://github.com/droidian/bluebinder.git /src
cd /src
git checkout -q cec1d04c449fad5696bcd8091117242b7038c05d
git apply /patch
make
cp bluebinder /out/
EOS

run "$engine" run --rm --security-opt label=disable --arch arm64 \
  -v "$COMMON_ROOT/keys:/keys:ro" -v "$COMMON_ROOT/patches/bluebinder-sync-train.patch:/patch:ro" \
  -v "$out:/out" docker.io/library/debian:trixie bash -c "$BUILD"

[[ "$DRY_RUN" == "0" ]] || { ok "dry run done"; exit 0; }
[[ -s "$out/bluebinder" ]] || die "bluebinder was not built"
ok "patched bluebinder in $out"
