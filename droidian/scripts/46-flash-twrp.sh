#!/usr/bin/env bash
# 46-flash-twrp.sh — put a TWRP rescue system on slot b of a phone that runs Linux from slot a.
# WRITES TO THE PHONE. Run it yourself, not an agent. Start in bootloader fastboot.
# UNTESTED on a phone in this form.
#
# Writes only boot, init_boot, dtbo, vbmeta* (stock 2.6) and vendor_boot (TWRP 0.1) on slot b.
# It never changes the active slot. ANYTHING ON SLOT B IS REPLACED: do not run it if a system
# is installed there. fastboot cannot tell, so this script cannot check that for you.
#
# Needs $WORK_ROOT/stock/U2.6 (common/installer/extract-stock.sh) and
# $WORK_ROOT/downloads/twrp-0.1 (common/installer/fetch-twrp.sh).
# Default dry-run. DRY_RUN=0 to flash. A real run asks you to type YES.
source "$(dirname "$0")/lib.sh"
banner_dry_run

SLOT=b
STOCK_PARTS=(boot init_boot dtbo vbmeta vbmeta_system vbmeta_vendor)
stock="$WORK_ROOT/stock/U2.6"
twrp="$WORK_ROOT/downloads/twrp-0.1"
stock_sums="${STOCK_SUMS:-$COMMON_ROOT/installer/stock-U2.6.sha256}"
twrp_sums="${TWRP_SUMS:-$COMMON_ROOT/installer/twrp-0.1.sha256}"

# <image dir> <checksum list> <partition> — the image exists, matches its pin and fits.
check_image() {
  local file="$1/$3.img" want
  if [[ ! -s "$file" ]]; then
    [[ "$DRY_RUN" == "0" ]] && die "missing $file"
    warn "not downloaded yet: $file"
    return 0
  fi
  want=$(awk -v f="$3.img" '$2 == f {print $1}' "$2")
  [[ -n "$want" && $(sha256sum < "$file") == "$want  -" ]] || die "checksum failed or not listed: $file"
  check_size "$file" "$3"
}

# All seven images are checked before the phone is asked anything, so nothing stops halfway.
for p in "${STOCK_PARTS[@]}"; do check_image "$stock" "$stock_sums" "$p"; done
check_image "$twrp" "$twrp_sums" vendor_boot

if [[ "$DRY_RUN" != "0" ]]; then
  printf '[dry ] would check: product, unlocked, bootloader (not fastbootd), slot a active\n'
else
  need fastboot sha256sum
  [[ -n "$(fastboot devices)" ]] || die "no fastboot device (power off, then hold Volume Down + Power)"
  product=$(fb_getvar product)
  [[ "$product" == "$FASTBOOT_PRODUCT" ]] || die "fastboot product is '$product', expected '$FASTBOOT_PRODUCT' — refusing"
  [[ "$(fb_getvar is-userspace)" != "yes" ]] || die "phone is in fastbootd; run: fastboot reboot bootloader"
  [[ "$(fb_getvar unlocked)" == "yes" ]] || die "bootloader is not unlocked"
  active=$(fb_getvar current-slot)
  [[ "$active" == "a" ]] || die "the active slot is '${active:-unknown}', not 'a' — refusing to overwrite slot b"
  ok "$product, unlocked, in bootloader, slot a active"
fi

confirm "REPLACE everything on slot b with a TWRP rescue system? A system installed on slot b is lost."

for p in "${STOCK_PARTS[@]}"; do
  # Verification is turned off in vbmeta only; that is the combination TWRP was seen to start with.
  flags=()
  [[ "$p" != "vbmeta" ]] || flags=(--disable-verity --disable-verification)
  run fastboot ${flags[@]+"${flags[@]}"} flash "${p}_$SLOT" "$stock/$p.img"
done
run fastboot flash "vendor_boot_$SLOT" "$twrp/vendor_boot.img"

if [[ "$DRY_RUN" == "0" ]]; then
  ok "TWRP is on slot b. Slot a is still the active slot."
else
  ok "dry run finished; nothing was written. After a real run:"
fi
info "To start TWRP: fastboot set_active b, then fastboot reboot and hold Volume Up + Power."
info "To go back: in TWRP use Reboot -> Slot A, or in fastboot run: fastboot set_active a"
info "If the computer does not see TWRP: tap Mount -> Disable MTP, then replug."
info "Never use Reboot -> System while slot b is active: slot b has no system."
