#!/bin/sh
# The panel can stay at level 0 (black), or at another level than the system believes, because a
# level set while the panel is not ready never reaches it and an unchanged value is ignored.
# Send the current level again when the display turns on, and repeatedly while starting up.
L=${BACKLIGHT:-/sys/class/leds/lcd-backlight/brightness}
D=${DPMS:-/sys/class/drm/card0-DSI-1/dpms}
UP=${UPTIME:-/proc/uptime}

resend() {
    read -r v < "$L" || return 0
    [ "$v" -gt 1 ] || return 0
    echo $((v - 1)) > "$L"
    echo "$v" > "$L"
}

was=
while :; do
    now=
    read -r now < "$D" 2>/dev/null || true
    read -r up _ < "$UP"
    if [ "$now" = On ] && { [ "$was" != On ] || [ "${up%.*}" -lt 180 ]; }; then
        sleep "${SETTLE:-1}"
        resend
    fi
    was=$now
    [ -z "$ONCE" ] || exit 0
    sleep 2
done
