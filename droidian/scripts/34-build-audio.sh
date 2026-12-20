#!/usr/bin/env bash
# 34-build-audio.sh — rebuild one audio module with ../../common/patches/audio-dsp-no-buffer.patch.
# Needs the kernel source and the linux-headers and linux-image debs of the flashed kernel.
# Output: $WORK_ROOT/audio/snd-soc-audiodsp-common.ko. Default dry-run. DRY_RUN=0 to act.
# Set AUDIO_KERNEL_SRC if the kernel source is not at $KERNEL_DIR.
source "$(dirname "$0")/lib.sh"
banner_dry_run
engine="${AUDIO_ENGINE:-$CONTAINER_ENGINE}"
src="${AUDIO_KERNEL_SRC:-$KERNEL_DIR}"
need "$engine" patch
[[ -f "$src/sound/soc/mediatek/audio_dsp/mtk-dsp-common.c" || "$DRY_RUN" != "0" ]] || die "no kernel source at $src"

work="$WORK_ROOT/audio-build"
run rm -rf "$work" "$WORK_ROOT/audio"
run mkdir -p "$work/tree/sound/soc" "$work/out" "$work/headers" "$WORK_ROOT/audio"
run cp -a "$src/sound/soc/mediatek" "$work/tree/sound/soc/"
run patch -s -d "$work/tree" -p1 -i "$COMMON_ROOT/patches/audio-dsp-no-buffer.patch"

# A current Debian image, because the Droidian build image is too old to install a native compiler.
# dwarves (pahole) is required: without it CONFIG_DEBUG_INFO_BTF_MODULES is dropped, struct module
# changes layout and the phone boot loops, although vermagic and symbol checksums still match.
# The offsets check at the end is what catches that.
read -r -d '' BUILD <<'EOS' || true
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get -o Acquire::Retries=8 install -y -qq clang lld llvm make gcc libc6-dev lz4 libelf-dev libssl-dev \
  bc bison flex kmod python3 dwarves binutils >/dev/null
one() { local f=("$@"); [ ${#f[@]} = 1 ] && [ -f "${f[0]}" ] || { echo "expected one ${f[0]}"; exit 1; }; echo "${f[0]}"; }
dpkg-deb -x "$(one /pkg/linux-headers-[0-9]*.deb)" /work/headers
dpkg-deb --fsys-tarfile "$(one /pkg/linux-image-[0-9]*.deb)" | tar -x -C /work/headers --wildcards '*/snd-soc-audiodsp-common.ko'
H=$(dirname "$(find /work/headers -name Module.symvers | head -1)")
K="O=/work/out ARCH=arm64 LLVM=1 CC=clang CROSS_COMPILE=aarch64-linux-gnu- CLANG_TRIPLE=aarch64-linux-gnu-"
I=/buildd/sources
cp "$H/.config" /work/out/.config
make -s -C $I $K olddefconfig
make -s -j"$(nproc)" -C $I $K LOCALVERSION= modules_prepare
cp "$H/Module.symvers" /work/out/
cp "$H/include/config/kernel.release" /work/out/include/config/kernel.release
cp "$H/include/generated/utsrelease.h" /work/out/include/generated/utsrelease.h
make -j"$(nproc)" -C $I M=sound/soc/mediatek/audio_dsp $K \
  KCFLAGS="-I$I/drivers/misc/mediatek/include -I$I/sound/soc/mediatek/audio_dsp" modules

new=/work/out/sound/soc/mediatek/audio_dsp/snd-soc-audiodsp-common.ko
old=$(find /work/headers -name snd-soc-audiodsp-common.ko | head -1)
layout() { readelf -rW "$1" | sed -n '/gnu.linkonce.this_module/,/^$/p' | awk 'NR>2 && NF {print $1, $5}'; }
[ -n "$(layout "$old")" ] && [ "$(layout "$old")" = "$(layout "$new")" ] || { echo "struct module layout differs; do not install"; exit 1; }
[ "$(modinfo -F vermagic "$old")" = "$(modinfo -F vermagic "$new")" ] || { echo "vermagic differs"; exit 1; }
diff <(modprobe --dump-modversions "$old" | sort) <(modprobe --dump-modversions "$new" | sort) || { echo "symbol checksums differ"; exit 1; }
strip --strip-debug "$new"
cp "$new" /out/
EOS

run "$engine" run --rm --security-opt label=disable \
  -v "$src:/buildd/sources:ro" -v "$work/tree/sound/soc/mediatek:/buildd/sources/sound/soc/mediatek" \
  -v "$work:/work" -v "$(readlink -f "$PACKAGES_DIR"):/pkg:ro" -v "$WORK_ROOT/audio:/out" \
  docker.io/library/debian:trixie bash -c "$BUILD"

[[ "$DRY_RUN" == "0" ]] || { ok "dry run done"; exit 0; }
[[ -s "$WORK_ROOT/audio/snd-soc-audiodsp-common.ko" ]] || die "the module was not built"
ok "patched audio module in $WORK_ROOT/audio"
