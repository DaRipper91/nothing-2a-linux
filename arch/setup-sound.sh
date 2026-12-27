#!/bin/sh
# Run as root inside the booted Arch system, with internet. Speaker, earpiece and microphone
# at every start.
# Usage: setup-sound.sh PATCHED_MODULE USERNAME
# PATCHED_MODULE is snd-soc-audiodsp-common.ko built by droidian/scripts/34-build-audio.sh.
# Without that patch, starting playback crashes the kernel.
set -eu
NEW=${1:?usage: setup-sound.sh PATCHED_MODULE USERNAME}
USERNAME=${2:?usage: setup-sound.sh PATCHED_MODULE USERNAME}
id "$USERNAME" >/dev/null
MOD=$(modinfo -n snd-soc-audiodsp-common)
[ -f "$NEW" ] || { echo "no such file: $NEW" >&2; exit 1; }
[ "$(modinfo -F vermagic "$NEW")" = "$(modinfo -F vermagic "$MOD")" ] || { echo "that module is for another kernel" >&2; exit 1; }
STATE=/var/lib/n2a-sound
mkdir -p $STATE
# Keep the stock module: not when the installed one is the patched one from an earlier run.
if ! cmp -s "$NEW" "$MOD" && ! sha256sum -c --status /etc/n2a-sound.enabled 2>/dev/null; then
    cp "$MOD" $STATE/stock.ko
fi
if [ -f $STATE/stock.ko ] && cmp -s "$NEW" $STATE/stock.ko; then echo "that is the unpatched module" >&2; exit 1; fi

pacman -S --noconfirm --needed alsa-utils pipewire pipewire-pulse wireplumber

install -m 644 "$NEW" "$MOD"
depmod -a
sha256sum "$MOD" > /etc/n2a-sound.enabled

# Only the service below loads these, after it has checked the patched module.
for m in adsp_v1 adsp_v2 snd_soc_mtk_common snd_soc_mtk_scp_ultra snd_soc_mt6886_afe \
         snd_soc_mt6368 mt6368_accdet mtk_sp_spk_amp snd_soc_tfa98xx mt6886_mt6368; do
    echo "blacklist $m"
done > /etc/modprobe.d/90-n2a-audio.conf

cat > /usr/local/sbin/n2a-sound <<'LOADER'
#!/bin/sh
MARK=/etc/n2a-sound.enabled
FLAG=/var/lib/n2a-sound/loading
LOADED=/run/n2a-sound.loaded
# A kernel update would put the unpatched module back.
sha256sum -c --status "$MARK" || { echo "the patched audio module has changed; sound left off"; exit 0; }
# Crash guard: the flag stays until the phone has been up for a while with sound loaded.
if [ -e "$FLAG" ]; then echo "an earlier start with sound did not last; sound left off (remove $FLAG to retry)"; exit 0; fi
touch "$FLAG"; sync
fail() { echo "FAILED: $1"; rm -f "$FLAG"; sync; exit 1; }
# The first one has no hardware alias; without it the codec never probes and no card appears.
for m in nvmem-mt635x-efuse snd-soc-mtk-common snd-soc-tfa98xx snd-soc-mt6886-afe mt6886-mt6368; do
    modprobe "$m" || fail "$m"
done
touch "$LOADED"
i=0
while [ ! -e /proc/asound/card0 ]; do
    i=$((i + 1)); [ "$i" -le 40 ] || fail "no sound card"
    sleep 1
done
# The driver offers an audio co-processor that is not running: switch it off everywhere.
for c in $(amixer -c 0 controls | grep -oE "dsp_[a-z0-9_]*_default_en"); do
    amixer -q -c 0 cset "name=$c" 0 || echo "could not set $c"
done
# Playback 1 to I2S3, which feeds both speaker amplifiers.
amixer -q -c 0 cset "name=I2S3_CH1 DL1_CH1" 1 || fail "speaker route"
amixer -q -c 0 cset "name=I2S3_CH2 DL1_CH2" 1 || fail "speaker route"
# Microphone 2 to Capture 1. The names and values are those in the stock audio_device.xml.
# A microphone that fails leaves the speaker working.
for set in "UL1_CH1 ADDA_UL_CH1=1" "UL1_CH2 ADDA_UL_CH2=1" "MISO0_MUX=UL1_CH2" "MISO1_MUX=UL1_CH2" \
           "ADC_R_Mux=Right Preamplifier" "PGA_R_Mux=AIN2" "DMIC0_MUX=DMIC_DATA1_R" \
           "DMIC1_MUX=DMIC_DATA1_R" "PGA1 Volume=3" "PGA2 Volume=3" "PGA3 Volume=3"; do
    amixer -q -c 0 cset "name=${set%%=*}" "${set#*=}" || echo "microphone: could not set ${set%%=*}"
done
systemd-run --quiet --on-active=180 rm -f "$FLAG"
LOADER
chmod 755 /usr/local/sbin/n2a-sound

cat > /usr/local/bin/n2a-earpiece <<'EAR'
#!/bin/sh
# n2a-earpiece on|off -- send sound to the earpiece instead of the speaker. Takes effect when the
# next sound starts.
case ${1:-} in
    on)  chip=1; profile=receiver ;;
    off) chip=0; profile=speaker ;;
    *)   echo "usage: n2a-earpiece on|off" >&2; exit 1 ;;
esac
amixer -q -c 0 cset name=TFA_CHIP_SELECTOR $chip && amixer -q -c 0 cset "name=TFA Profile" $profile
EAR
chmod 755 /usr/local/bin/n2a-earpiece

cat > /etc/systemd/system/n2a-sound.service <<'UNIT'
[Unit]
Description=Nothing Phone (2a) sound drivers and speaker route
# The card must exist before the desktop's audio server starts.
Before=sddm.service
After=local-fs.target alsa-restore.service alsa-state.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/n2a-sound
# A restart or shutdown soon after starting is not a crash.
ExecStop=/bin/sh -c '[ ! -e /run/n2a-sound.loaded ] || rm -f /var/lib/n2a-sound/loading'
TimeoutStartSec=90

[Install]
WantedBy=multi-user.target
UNIT

# There is no ALSA profile for this card. Keep the session manager from probing its 40-odd
# devices, and give PipeWire the one that reaches the speaker.
mkdir -p /etc/wireplumber/wireplumber.conf.d /etc/pipewire/pipewire.conf.d
cat > /etc/wireplumber/wireplumber.conf.d/90-n2a.conf <<'CONF'
monitor.alsa.rules = [
  {
    matches = [ { device.name = "~alsa_card.*" } ]
    actions = { update-props = { device.disabled = true } }
  }
]
CONF
cat > /etc/pipewire/pipewire.conf.d/90-n2a-speaker.conf <<'CONF'
context.objects = [
  {
    factory = adapter
    flags = [ nofail ]
    args = {
      factory.name     = api.alsa.pcm.sink
      node.name        = "n2a-speaker"
      node.description = "Speaker"
      media.class      = "Audio/Sink"
      api.alsa.path    = "plughw:0,0"
      audio.rate       = 48000
      audio.channels   = 2
      audio.position   = [ FL FR ]
    }
  }
  {
    factory = adapter
    flags = [ nofail ]
    args = {
      factory.name     = api.alsa.pcm.source
      node.name        = "n2a-microphone"
      node.description = "Microphone"
      media.class      = "Audio/Source"
      api.alsa.path    = "plughw:0,11"
      audio.rate       = 48000
      audio.channels   = 2
      audio.position   = [ FL FR ]
    }
  }
]
CONF

# The sound devices belong to this group; without it the desktop sees only a dummy output.
usermod -aG audio "$USERNAME"

systemctl daemon-reload
systemctl enable n2a-sound.service
systemctl --global enable pipewire.socket pipewire-pulse.socket wireplumber.service
echo "Done. Restart, then try: wpctl status"
