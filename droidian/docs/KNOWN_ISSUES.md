# Known issues: Droidian on the Nothing Phone (2a)

Seen on the one test phone, as of 2026-12-22. Full record: [Device-Distro Map](../../DEVICE_DISTRO_MAP.md).

## Does not work

| What | Why |
|---|---|
| Calls, texts, mobile data | Switched off on purpose (`ofono`, `ModemManager`). The test phone has no SIM, so they cannot be tested. |
| Fingerprint, auto-rotate | Switched off for now. |

## Problems and what to do

| Problem | What to do |
|---|---|
| The system disk is 8 GB and fills up; apps then fail in odd ways. | Run the storage choice in the installer's **After install: extras (storage, Bluetooth)**. To free space now: `sudo apt-get clean`, `sudo journalctl --vacuum-size=100M`, delete videos in `~/Videos`. |
| The phone does not sleep. | It sleeps only with the screen off **and** the USB cable out. SSH over USB cannot survive a sleep. |
| The screen stays black during the first start. | Wait; allow 25 minutes. If it is still black after the restart, press power once or twice. |
| The setup wizard's time zone page is wider than the screen. | New images skip the page; that has not been run from a clean install. |
| Video lags slightly behind sound. | Not fixed. |
| Bluetooth is off on images built without the patched `bluebinder`. | Run `DRY_RUN=0 bash droidian/scripts/36-build-bluebinder.sh`, then the installer's "After install: extras (storage, Bluetooth)", choice 2. Known limit: the script passes `--arch arm64` to the container engine, and `docker run` (29.10.2, the configured default) rejects that flag. No working engine setting has been verified. |
| Bluetooth takes about a minute longer than the rest at start-up. | Wait; its first start times out and the second works. |
| A restart stays on the Droidian logo. | A fix is in. If it lasts more than 6 minutes, hold Power until the screen goes off and report it. |

## Do not

- Do not load `adsp_v1`, `adsp_v2` or other sound drivers by hand: this has crashed the kernel.
- Do not restart `lxc@android` on a running phone.

## Not tried

Bluetooth sound, USB-C headphones, GPS, flashlight, vibration, Glyph lights, proximity sensor, suspend over long
periods.

The full install from stock Nothing OS has been run once, by an outside tester.
