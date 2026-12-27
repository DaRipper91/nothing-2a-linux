#!/usr/bin/env python3
"""Touch app grid for the Sway desktop. Sits between the top bar and the dock.

The idea of a touch grid here came from Roman's grid-launcher (github.com/nikoro01/grid-launcher);
this is a separate program.
"""
import os
import re

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, Gio, GLib, Gtk, GtkLayerShell, Pango  # noqa: E402

# The same colours as waybar.css and wofi.css.
CSS = b"""
* { font-family: "Comfortaa"; font-size: 13px; text-shadow: none; box-shadow: none; }
window { background-color: rgba(12,14,18,0.97); }
label { color: #bee3ff; }
entry { background-color: #101317; color: #bee3ff; border: 1px solid #385c84;
  border-radius: 12px; min-height: 44px; font-size: 15px; }
flowboxchild { padding: 3px; }
button { background-image: none; background-color: transparent; border: 1px solid transparent;
  border-radius: 14px; padding: 8px 2px; }
button:active { background-color: #385c84; border-color: #82acd6; }
#close { background-color: #181c23; border-color: #385c84; min-height: 44px; min-width: 52px; }
#close label { color: #ff4d6d; font-size: 18px; }
"""


# Helpers and developer tools that come in with other packages. To choose your own list, put one
# desktop file name per line in HIDDEN_FILE; an empty file shows everything.
HIDDEN_FILE = os.path.expanduser("~/.config/n2a-apps/hidden")
CLUTTER = {
    "footclient.desktop", "foot-server.desktop", "lstopo.desktop",
    "assistant.desktop", "designer.desktop", "linguist.desktop", "qdbusviewer.desktop",
    "org.qt-project.qdbusviewer.desktop", "qv4l2.desktop", "qvidcap.desktop",
    "xgps.desktop", "xgpsspeed.desktop",
}


def hidden_apps(path=HIDDEN_FILE):
    try:
        with open(path, encoding="utf-8") as f:
            return {line.strip() for line in f if line.strip() and not line.startswith("#")}
    except OSError:
        return CLUTTER


def installed_apps(hidden):
    """One entry per application, hidden ones left out, sorted by name."""
    apps = [a for a in Gio.AppInfo.get_all() if a.should_show() and a.get_id() not in hidden]
    return sorted(apps, key=lambda a: a.get_display_name().lower())


def launch(app):
    if app.get_boolean("Terminal"):
        # GLib does not know foot, so start terminal programs in it here.
        command = re.sub(r"\s%[a-zA-Z]", "", app.get_commandline() or "")
        _, argv = GLib.shell_parse_argv(command)
        GLib.spawn_async(["foot"] + argv, flags=GLib.SpawnFlags.SEARCH_PATH)
    else:
        app.launch([], None)


class Grid(Gtk.Window):
    def __init__(self):
        super().__init__()
        GtkLayerShell.init_for_window(self)
        # The TOP layer keeps the bars and lets the on-screen keyboard push the grid up.
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.TOP)
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.ON_DEMAND)
        for edge in (GtkLayerShell.Edge.TOP, GtkLayerShell.Edge.BOTTOM,
                     GtkLayerShell.Edge.LEFT, GtkLayerShell.Edge.RIGHT):
            GtkLayerShell.set_anchor(self, edge, True)

        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10, margin=10)
        self.add(box)

        top = Gtk.Box(spacing=10)
        box.pack_start(top, False, False, 0)
        self.search = Gtk.SearchEntry(placeholder_text="Search apps")
        top.pack_start(self.search, True, True, 0)
        close = Gtk.Button(label="\u2715", name="close")
        close.connect("clicked", lambda _: Gtk.main_quit())
        top.pack_start(close, False, False, 0)

        self.flow = Gtk.FlowBox(homogeneous=True, valign=Gtk.Align.START,
                                selection_mode=Gtk.SelectionMode.NONE,
                                min_children_per_line=4, max_children_per_line=4)
        for app in installed_apps(hidden_apps()):
            self.flow.add(self.tile(app))
        self.flow.set_filter_func(self.matches)
        self.search.connect("search-changed", lambda _: self.flow.invalidate_filter())

        scrolled = Gtk.ScrolledWindow()
        scrolled.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        scrolled.add(self.flow)
        box.pack_start(scrolled, True, True, 0)
        # Nothing has the focus at first, so the keyboard stays down until search is tapped.
        self.set_focus(None)

    def tile(self, app):
        content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        icon = app.get_icon() or Gio.ThemedIcon.new("application-x-executable")
        image = Gtk.Image.new_from_gicon(icon, Gtk.IconSize.DIALOG)
        image.set_pixel_size(64)
        content.pack_start(image, False, False, 0)
        label = Gtk.Label(label=app.get_display_name(), justify=Gtk.Justification.CENTER,
                          wrap=True, wrap_mode=Pango.WrapMode.WORD_CHAR, lines=2,
                          ellipsize=Pango.EllipsizeMode.END, max_width_chars=12)
        content.pack_start(label, False, False, 0)
        button = Gtk.Button()
        button.add(content)
        button.connect("clicked", self.open, app)
        button.search_text = " ".join(filter(None, (
            app.get_display_name(), app.get_description(), app.get_id()))).lower()
        return button

    def matches(self, child):
        return self.search.get_text().strip().lower() in child.get_child().search_text

    def open(self, _button, app):
        try:
            launch(app)
        except GLib.Error as error:
            print("could not start", app.get_display_name(), error)
        Gtk.main_quit()


def main():
    provider = Gtk.CssProvider()
    provider.load_from_data(CSS)
    Gtk.StyleContext.add_provider_for_screen(
        Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    grid = Grid()
    grid.connect("destroy", Gtk.main_quit)
    grid.show_all()
    grid.set_focus(None)
    Gtk.main()


if __name__ == "__main__":
    main()
