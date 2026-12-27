#!/usr/bin/env python3
"""Checks for the panel and app grid logic. GTK is stubbed, so this runs without it."""
import importlib.util
import pathlib
import sys
import types
import unittest
from unittest import mock

HERE = pathlib.Path(__file__).resolve().parent


def load(name):
    gi = types.ModuleType("gi")
    gi.require_version = lambda *a: None
    repository = types.ModuleType("gi.repository")
    for module in ("Gdk", "Gio", "GLib", "Gtk", "GtkLayerShell", "Pango"):
        setattr(repository, module, mock.MagicMock(name=module))
    repository.Gtk.Window = object
    with mock.patch.dict(sys.modules, {"gi": gi, "gi.repository": repository}):
        spec = importlib.util.spec_from_file_location(name, HERE / f"{name}.py")
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
    return module


def app(app_id, name, terminal=False, command="", shown=True):
    fake = mock.MagicMock()
    fake.get_id.return_value = app_id
    fake.get_display_name.return_value = name
    fake.get_boolean.return_value = terminal
    fake.get_commandline.return_value = command
    fake.should_show.return_value = shown
    return fake


class AppsTest(unittest.TestCase):
    def setUp(self):
        self.apps = load("apps")

    def test_hidden_and_listed_entries_are_left_out_and_the_rest_sorted(self):
        self.apps.Gio.AppInfo.get_all.return_value = [
            app("vim.desktop", "vim"), app("b.desktop", "Beta"), app("a.desktop", "alpha"),
            app("footserver.desktop", "Foot Server"), app("x.desktop", "Secret", shown=False),
        ]
        names = [a.get_display_name() for a in self.apps.installed_apps({"footserver.desktop"})]
        self.assertEqual(names, ["alpha", "Beta", "vim"])

    def test_hidden_list_reads_ids_and_skips_comments(self):
        with mock.patch("builtins.open", mock.mock_open(read_data="# note\nfoo.desktop\n\n bar.desktop \n")):
            self.assertEqual(self.apps.hidden_apps("any"), {"foo.desktop", "bar.desktop"})

    def test_missing_hidden_list_falls_back_to_the_built_in_one(self):
        with mock.patch("builtins.open", side_effect=OSError):
            self.assertEqual(self.apps.hidden_apps("any"), self.apps.CLUTTER)

    def test_terminal_program_starts_in_foot_without_field_codes(self):
        self.apps.GLib.shell_parse_argv.side_effect = lambda c: (True, c.split())
        self.apps.launch(app("vim.desktop", "Vim", terminal=True, command="vim %F"))
        self.assertEqual(self.apps.GLib.spawn_async.call_args[0][0], ["foot", "vim"])

    def test_window_program_is_launched_directly(self):
        program = app("kate.desktop", "Kate")
        self.apps.launch(program)
        program.launch.assert_called_once_with([], None)


class PanelTest(unittest.TestCase):
    def setUp(self):
        self.panel = load("panel")

    def test_earpiece_state_comes_from_the_amplifier_profile(self):
        self.assertFalse(self.panel.earpiece_on("  ; Item #0 'speaker'\n  : values=0\n"))
        self.assertTrue(self.panel.earpiece_on("  : values=1\n"))
        self.assertFalse(self.panel.earpiece_on(""))

    def test_unreadable_number_is_zero(self):
        self.assertEqual(self.panel.read_int("/nonexistent"), 0)


if __name__ == "__main__":
    unittest.main()
