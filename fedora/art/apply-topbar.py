#!/usr/bin/python3
# Run on the phone as root. Picture background for the Wayfire top bar; safe to run again.
import pathlib, shutil, pwd, os, re
D = pathlib.Path('/home/fedora/.config/n2a-wayfire'); art = D / 'art'
shutil.copy(pathlib.Path(__file__).parent / 'topbar.png', art / 'topbar.png')
css = D / 'style.css'
if not (D / 'style.css.before-topbar').exists(): shutil.copy(css, D / 'style.css.before-topbar')
s = css.read_text().split('\n/* rendered top bar */')[0]
s += f'\n/* rendered top bar */\nwindow#waybar.top {{ background: #05070c url("{art}/topbar.png") no-repeat center; background-size: 100% 100%; }}\n' \
     'window#waybar.top label { text-shadow: 0 1px 3px #000000; }\n'
css.write_text(s)
u = pwd.getpwnam('fedora')
for p in [css, art / 'topbar.png', D / 'style.css.before-topbar']: os.chown(p, u.pw_uid, u.pw_gid)
print('applied')
