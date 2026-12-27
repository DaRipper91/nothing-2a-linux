#!/usr/bin/env python3
"""Quick settings for the Sway desktop: brightness, volume, Wi-Fi, earpiece, restart, power off.

Opened from the status items in the top bar. Tap outside the panel to close it.
"""
import shutil
import subprocess

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell  # noqa: E402

BACKLIGHT = "/sys/class/leds/lcd-backlight"
SINK = "@DEFAULT_AUDIO_SINK@"

# The same colours as waybar.css and wofi.css.
CSS = b"""
* { font-family: "Comfortaa"; font-size: 14px; text-shadow: none; box-shadow: none; }
window { background-color: rgba(0,0,0,0.45); }
#panel { background-color: #0c0e12; border-bottom: 2px solid #82acd6; padding: 14px; }
label { color: #bee3ff; }
#note { color: #7991b4; font-size: 11px; }
scale { padding: 6px 4px; }
scale trough { background-color: #181c23; border: 1px solid #385c84; border-radius: 10px; min-height: 16px; }
scale highlight { background-image: none; background-color: #82acd6; border-radius: 10px; }
scale slider { min-width: 30px; min-height: 30px; margin: -8px; border-radius: 15px;
  background-image: none; background-color: #bee3ff; border: 1px solid #385c84; }
button { background-image: none; background-color: #181c23; border: 1px solid #385c84;
  border-radius: 12px; min-height: 52px; }
button:checked { background-color: #385c84; border-color: #82acd6; }
button:checked label { color: #ffffff; }
button.danger label { color: #ff4d6d; }
"""


def output(*command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def read_int(path):
    try:
        with open(path) as f:
            return int(f.read())
    except (OSError, ValueError):
        return 0


def earpiece_on(amixer_text):
    """Whether amixer's report of the amplifier profile says anything but item 0, the speaker."""
    text = amixer_text.rstrip()
    return ": values=" in text and not text.endswith("values=0")


class Panel(Gtk.Window):
    def __init__(self):
        super().__init__()
        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        for edge in (GtkLayerShell.Edge.TOP, GtkLayerShell.Edge.BOTTOM,
                     GtkLayerShell.Edge.LEFT, GtkLayerShell.Edge.RIGHT):
            GtkLayerShell.set_anchor(self, edge, True)
        visual = self.get_screen().get_rgba_visual()
        if visual:
            self.set_visual(visual)

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        self.add(outer)
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10, name="panel")
        outer.pack_start(box, False, False, 0)
        outside = Gtk.EventBox()
        outside.set_visible_window(False)
        outside.add_events(Gdk.EventMask.BUTTON_RELEASE_MASK | Gdk.EventMask.TOUCH_MASK)
        outside.connect("button-release-event", lambda *_: Gtk.main_quit())
        outer.pack_start(outside, True, True, 0)

        maximum = read_int(BACKLIGHT + "/max_brightness")
        if maximum:
            now = round(100 * read_int(BACKLIGHT + "/brightness") / maximum)
            # Never to zero: a black screen cannot be turned back up by touch.
            self.slider(box, "Brightness", 5, now,
                        lambda v: self.set_brightness(round(v * maximum / 100)))

        words = output("wpctl", "get-volume", SINK).split()
        volume = round(float(words[1]) * 100) if len(words) > 1 else 0
        self.slider(box, "Volume", 0, volume,
                    lambda v: subprocess.Popen(["wpctl", "set-volume", SINK, f"{round(v)}%"]))

        row = Gtk.Box(spacing=10, homogeneous=True)
        box.pack_start(row, False, False, 0)
        self.toggle(row, "Wi-Fi", output("nmcli", "radio", "wifi").strip() == "enabled",
                    lambda on: subprocess.Popen(["nmcli", "radio", "wifi", "on" if on else "off"]))
        # Only where setup-sound.sh has been run.
        if shutil.which("n2a-earpiece"):
            self.toggle(row, "Earpiece",
                        earpiece_on(output("amixer", "-c", "0", "cget", "name=TFA Profile")),
                        lambda on: subprocess.Popen(["n2a-earpiece", "on" if on else "off"]))

        row = Gtk.Box(spacing=10, homogeneous=True)
        box.pack_start(row, False, False, 0)
        self.confirm(row, "Restart", "Tap again to restart", ["systemctl", "reboot"])
        self.confirm(row, "Power off", "Unplug, then tap again", ["systemctl", "poweroff"])

        note = Gtk.Label(label="Tap below to close", name="note")
        box.pack_start(note, False, False, 0)

    def slider(self, box, title, low, value, apply):
        label = Gtk.Label(label=title, xalign=0)
        box.pack_start(label, False, False, 0)
        scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, low, 100, 1)
        scale.set_draw_value(False)
        scale.set_value(max(low, min(100, value)))
        scale.connect("value-changed", lambda s: apply(s.get_value()))
        box.pack_start(scale, False, False, 0)

    def toggle(self, row, title, active, apply):
        button = Gtk.ToggleButton(label=title)
        button.set_active(active)
        button.connect("toggled", lambda b: apply(b.get_active()))
        row.pack_start(button, True, True, 0)

    def confirm(self, row, title, question, command):
        button = Gtk.Button(label=title)
        button.get_style_context().add_class("danger")

        def clicked(b):
            if b.get_label() == question:
                subprocess.Popen(command)
                return
            b.set_label(question)
            GLib.timeout_add_seconds(4, lambda: b.set_label(title) and False)

        button.connect("clicked", clicked)
        row.pack_start(button, True, True, 0)

    def set_brightness(self, value):
        try:
            with open(BACKLIGHT + "/brightness", "w") as f:
                f.write(str(value))
        except OSError as error:
            print("brightness:", error)


def main():
    provider = Gtk.CssProvider()
    provider.load_from_data(CSS)
    Gtk.StyleContext.add_provider_for_screen(
        Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    panel = Panel()
    panel.connect("destroy", Gtk.main_quit)
    panel.show_all()
    Gtk.main()


if __name__ == "__main__":
    main()
