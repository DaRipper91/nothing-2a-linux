#!/usr/bin/python3
"""Make Wayfire's bar from Sway's: usage wayfire-dock.py SWAY_JSON OUT_JSON STYLE_CSS."""
import json, pathlib, sys

src, out, css = map(pathlib.Path, sys.argv[1:])
bars = json.loads(src.read_text())
for bar in bars:
    if 'modules-left' in bar:
        bar['modules-left'] = [m for m in bar['modules-left'] if not m.startswith('sway/')]
    if bar.get('name') == 'dock':
        if 'custom/cube' not in bar['modules-center']:
            bar['modules-center'].insert(0, 'custom/cube')
        bar['custom/cube'] = {
            'format': "<span font_family='Symbols Nerd Font' font='22'>\U000f01a7</span>\n<span font='9'>Cube</span>",
            'tooltip': False, 'justify': 'center', 'on-click': '/usr/local/bin/n2a-cube'}
        bar['custom/close']['on-click'] = 'wlrctl toplevel close state:focused'
out.write_text(json.dumps(bars, indent=2) + '\n')
style = css.read_text()
if '#custom-cube' not in style:
    css.write_text(style.replace('#custom-apps', '#custom-cube, #custom-apps'))
