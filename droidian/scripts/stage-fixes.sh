#!/usr/bin/env bash
# stage-fixes.sh <dir> — collect what droidian/device/install.sh needs on the phone into <dir>.
# Used by 55-device-fixes.sh (running phone) and 60-build-userdata.sh (new image).
source "$(dirname "$0")/lib.sh"
need tar ar
stage=${1:?usage: stage-fixes.sh <dir>}

shopt -s nullglob
image=("$PACKAGES_DIR"/linux-image-[0-9]*.deb)
# Modules must match the flashed kernel, so there may be only one to choose from.
((${#image[@]} == 1)) || die "expected one linux-image deb in $PACKAGES_DIR, found ${#image[@]}"
# A Mali build from 32-build-mali.sh wins over the prebuilt copy in the repo.
mali=("$WORK_ROOT"/mali/*.ko)
((${#mali[@]})) || mali=("$COMMON_ROOT"/drivers/mali/*.ko)
wifi=("$COMMON_ROOT"/drivers/wifi-bt/*.ko)
((${#mali[@]} && ${#wifi[@]})) || die "GPU or Wi-Fi drivers missing from $COMMON_ROOT/drivers"

if [[ -s "$WORK_ROOT/audio/snd-soc-audiodsp-common.ko" ]]; then
  mkdir -p "$stage/audio"
  cp "$WORK_ROOT/audio/snd-soc-audiodsp-common.ko" "$stage/audio/"
else warn "no patched audio module (34-build-audio.sh): installing without sound"
fi

if [[ -s "$WORK_ROOT/bluetooth/bluebinder" ]]; then
  mkdir -p "$stage/bluetooth"
  cp "$WORK_ROOT/bluetooth/bluebinder" "$STARTER_ROOT/../common/installer/bluetooth.py" "$stage/bluetooth/"
else warn "no patched bluebinder (36-build-bluebinder.sh): installing without Bluetooth"
fi

mkdir -p "$stage/mali" "$stage/wifi-bt" "$stage/modules" "$stage/x"
cp -a "$STARTER_ROOT/device/." "$stage/"
cp -a "$COMMON_ROOT/sparse" "$COMMON_ROOT/wifi-up.sh" "$stage/"
cp "${mali[@]}" "$stage/mali/"
cp "${wifi[@]}" "$stage/wifi-bt/"
(cd "$stage/x" && ar x "${image[0]}" && tar -xf data.tar.*)
cp -a "$stage"/x/lib/modules/. "$stage/modules/"
rm -rf "$stage/x"
