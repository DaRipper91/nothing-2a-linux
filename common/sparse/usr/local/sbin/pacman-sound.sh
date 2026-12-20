#!/bin/sh
# Loads the Nothing Phone (2a) sound drivers. Only with the patched audio module: without it,
# starting playback crashes the kernel. install.sh records that module's checksum in MARK.
MARK=${PACMAN_SOUND_MARK:-/etc/pacman-sound.enabled}
FLAG=${PACMAN_SOUND_FLAG:-/var/lib/pacman-sound.loading}
LOADED=${PACMAN_SOUND_LOADED:-/run/pacman-sound.loaded}
CARD=${PACMAN_SOUND_CARD:-/proc/asound/card0}
[ -f "$MARK" ] || exit 0
# A kernel update would put the unpatched module back.
sha256sum -c --status "$MARK" || { echo "the patched audio module has changed; sound left off"; exit 0; }
# Crash guard: the flag stays until the phone has been up for a while with sound loaded.
if [ -e "$FLAG" ]; then echo "an earlier start with sound did not last; sound left off (remove $FLAG to retry)"; exit 0; fi
touch "$FLAG"; sync
fail() { echo "FAILED: $1"; rm -f "$FLAG"; sync; exit 1; }
for m in snd-soc-mtk-common snd-soc-tfa98xx snd-soc-mt6886-afe mt6886-mt6368; do
  modprobe "$m" || fail "$m"
done
touch "$LOADED"
i=0
while [ ! -e "$CARD" ]; do
  i=$((i + 1)); [ "$i" -le 30 ] || fail "no sound card"
  sleep 1
done
# The driver offers the audio DSP, which is not running. Android's audio library must be told not to
# use it, before pulseaudio starts, or nothing is heard.
for c in $(amixer -c 0 controls | sed -n "s/.*name='\(dsp_[a-z0-9_]*_default_en\)'.*/\1/p"); do
  amixer -q -c 0 cset "name=$c" 0 || echo "could not set $c"
done
systemd-run --quiet --on-active=180 rm -f "$FLAG"
