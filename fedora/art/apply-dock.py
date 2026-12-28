#!/usr/bin/python3
# Run on the phone as root. Picture buttons for the Wayfire dock; Sway's own files stay as they are.
import json, pathlib, shutil, pwd, os
H = pathlib.Path('/home/fedora/.config'); D = H / 'n2a-wayfire'; art = D / 'art'
src = pathlib.Path(__file__).parent
art.mkdir(exist_ok=True)
names = 'cube apps term files close keys'.split()
for n in names: shutil.copy(src / f'dock-{n}.png', art / f'{n}.png')
bar_file = D / 'waybar.json'
if not (D / 'waybar.json.before-art').exists(): shutil.copy(bar_file, D / 'waybar.json.before-art')
bars = json.loads(bar_file.read_text())
for bar in bars:
    if bar.get('name') == 'dock':
        bar['height'] = 100
        for n in names: bar[f'custom/{n}']['format'] = ' '
bar_file.write_text(json.dumps(bars, indent=2) + '\n')
css = (H / 'waybar/style.css').read_text() + '\n/* rendered dock buttons */\n'
for n in names:
    css += f'#custom-{n} {{ background: url("{art}/{n}.png") no-repeat center; background-size: 82px 82px; ' \
           'min-width: 82px; min-height: 82px; padding: 0; margin: 6px 2px; border: none; box-shadow: none; }\n'
    css += f'#custom-{n}:hover {{ background: url("{art}/{n}.png") no-repeat center; background-size: 78px 78px; }}\n'
(D / 'style.css').write_text(css)
ini = H / 'wayfire.ini'
ini.write_text(ini.read_text().replace('-s ~/.config/waybar/style.css', '-s ~/.config/n2a-wayfire/style.css'))
u = pwd.getpwnam('fedora')
for p in [D, art, *D.rglob('*')]: os.chown(p, u.pw_uid, u.pw_gid)
pathlib.Path('/home/fedora/use-gnome').unlink(missing_ok=True)      # the dock belongs to the cube desktop
print('applied')
