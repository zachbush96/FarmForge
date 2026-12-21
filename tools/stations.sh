#!/bin/bash
# Fresh isolated graphical routes. Never reads or resets ordinary farm slots.
set -euo pipefail
cd "$(dirname "$0")/.."
export STATION_MODE="${1:-play}"
[[ "$STATION_MODE" == play || "$STATION_MODE" == touch || "$STATION_MODE" == phone ]] || { echo 'Usage: tools/stations.sh [play|touch|phone]' >&2; exit 2; }
export FARMFORGE_GODOT="${FARMFORGE_GODOT:-$(command -v godot || echo "$HOME/Applications/FarmForgeTools/Godot.app/Contents/MacOS/Godot")}"
python3 -u - <<'PY'
import os, pathlib, shutil, subprocess, tempfile
mode = os.environ['STATION_MODE']
base = pathlib.Path(tempfile.mkdtemp(prefix={'play':'ForgeStationsPlay-', 'touch':'ForgeStationsTouch-', 'phone':'ForgePhone-'}[mode]))
shutil.copytree('game', base / 'game', ignore=shutil.ignore_patterns('.godot'))
project = base / 'game/project.godot'
project.write_text(project.read_text().replace('config/name="FarmForge"', 'config/name="' + base.name + '"'))
cap = base / 'cap'
cap.mkdir()
godot = os.environ['FARMFORGE_GODOT']
print('Isolated route:', base)
with (base / 'import.log').open('w') as log:
    subprocess.run([godot, '--headless', '--path', str(base / 'game'), '--import'], stdout=log, stderr=log, check=True)
size = os.environ.get('SIZE', '1280x720' if mode == 'play' else '844x390')
args = [godot, '--path', str(base / 'game'), '--resolution', size, '--audio-driver', 'Dummy']
if mode == 'play':
    # Check the unwrapped project entry point before the input harness.
    subprocess.run(args + ['--quit-after', '120'], check=True)
env = dict(os.environ, STATION_CAPTURE=str(cap), PHONE_SIDE=os.environ.get('PHONE_SIDE','59'), PHONE_BOTTOM=os.environ.get('PHONE_BOTTOM','21'), PHONE_TOP=os.environ.get('PHONE_TOP','0'))
script = 'res://tests/phone_layout.gd' if mode == 'phone' else 'res://tests/stations_' + mode + '.gd'
subprocess.run(args + ['--script', script], env=env, check=True)
if mode in ['play', 'phone']:
    # Reopen the same isolated save; never delete it to obtain a fresh run.
    env['PHONE_RESTORE' if mode == 'phone' else 'STATION_RESTORE'] = 'yes'
    subprocess.run(args + ['--script', script], env=env, check=True)
print('Viewport captures:', cap)
PY
