#!/bin/bash
# Fresh isolated tests and graphical routes. Never reads ordinary farm slots.
set -euo pipefail
cd "$(dirname "$0")/.."
export STATION_MODE="${1:-play}"
[[ "$STATION_MODE" =~ ^(check|play|touch|phone|trip)$ ]] || { echo 'Usage: tools/stations.sh [check|play|touch|phone|trip]' >&2; exit 2; }
export FARMFORGE_GODOT="${FARMFORGE_GODOT:-$(command -v godot || echo "$HOME/Applications/FarmForgeTools/Godot.app/Contents/MacOS/Godot")}"
python3 -u - <<'PY'
import os, pathlib, shutil, subprocess, tempfile
mode = os.environ['STATION_MODE']
prefix = {'check':'ForgeStations-', 'play':'ForgeStationsPlay-', 'touch':'ForgeStationsTouch-', 'phone':'ForgePhone-', 'trip':'ForgeTrip-'}
base = pathlib.Path(tempfile.mkdtemp(prefix=prefix[mode]))
shutil.copytree('game', base / 'game', ignore=shutil.ignore_patterns('.godot'))
project = base / 'game/project.godot'
if project.read_text().count('config/name="FarmForge"') != 1:
    raise SystemExit('Could not give the test project a unique identity.')
project.write_text(project.read_text().replace('config/name="FarmForge"', 'config/name="' + base.name + '"'))
cap = base / 'cap'
cap.mkdir()
godot = os.environ['FARMFORGE_GODOT']
print('Isolated route:', base)
with (base / 'import.log').open('w') as log:
    subprocess.run([godot, '--headless', '--path', str(base / 'game'), '--import'], stdout=log, stderr=log, check=True)
if 'ERROR:' in (base / 'import.log').read_text():
    raise SystemExit('Import errors. Check import.log in the isolated route.')
if mode == 'check':
    shutil.copy('ASSET_MANIFEST.json', base)
    for suite in ['simulation_test','economy','progression','qa_regressions','asset_test','cargo_test','stations_test']:
        args = [godot, '--headless', '--path', str(base / 'game'), '--script', 'res://tests/' + suite + '.gd']
        result = subprocess.run(args + ['--','--stress'], capture_output=True, text=True, timeout=180)
        output = result.stdout + result.stderr
        (base / (suite + '.log')).write_text(output)
        print(output.strip())
        if result.returncode or 'ERROR:' in output:
            raise SystemExit('Failed suite ' + suite)
    raise SystemExit(0)
default_size = {'play':'1280x720','trip':'390x844'}.get(mode, '844x390')
size = os.environ.get('SIZE', default_size)
args = [godot, '--path', str(base / 'game'), '--resolution', size, '--audio-driver', 'Dummy']
if mode == 'play':
    # Check the unwrapped project entry point before the input harness.
    subprocess.run(args + ['--quit-after', '120'], check=True)
env = dict(os.environ, STATION_CAPTURE=str(cap), PHONE_SIDE=os.environ.get('PHONE_SIDE','59'), PHONE_BOTTOM=os.environ.get('PHONE_BOTTOM','21'), PHONE_TOP=os.environ.get('PHONE_TOP','0'))
extra = []
if mode == 'trip':
    env.update(PHONE_SIDE='0', PHONE_BOTTOM='34', PHONE_TOP='58', PHONE_DENSITY=str(int(size.split('x')[0])/390))
    extra = ['--fixed-fps','30','--disable-vsync','--borderless']
    if os.environ.get('MOVIE') == 'yes':
        extra += ['--write-movie', str(base / 'field-trip.avi')]
script = {'trip':'res://tests/field_trip.gd','phone':'res://tests/phone_layout.gd'}.get(mode, 'res://tests/stations_' + mode + '.gd')
subprocess.run(args + extra + ['--script', script], env=env, check=True)
if mode in ['play', 'phone', 'trip']:
    # Reopen the same isolated save; never delete it to obtain a fresh run.
    env['STATION_RESTORE' if mode == 'play' else 'PHONE_RESTORE'] = 'yes'
    subprocess.run(args + ['--script', script], env=env, check=True)
print('Viewport captures:', cap)
PY
