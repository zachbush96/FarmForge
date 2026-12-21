#!/bin/bash
# Fresh isolated tests and graphical routes. Never reads ordinary farm slots.
set -euo pipefail
cd "$(dirname "$0")/.."
export STATION_MODE="${1:-play}"
[[ "$STATION_MODE" =~ ^(check|play|touch|phone|trip|road|valley)$ ]] || { echo 'Usage: tools/stations.sh [check|play|touch|phone|trip|road|valley]' >&2; exit 2; }
export FARMFORGE_GODOT="${FARMFORGE_GODOT:-$(command -v godot || echo "$HOME/Applications/FarmForgeTools/Godot.app/Contents/MacOS/Godot")}"
python3 -u - <<'PY'
import json, os, pathlib, shutil, subprocess, tempfile
mode = os.environ['STATION_MODE']
prefix = {'check':'ForgeStations-', 'play':'ForgeStationsPlay-', 'touch':'ForgeStationsTouch-', 'phone':'ForgePhone-', 'trip':'ForgeTrip-'}
prefix.update(road='ForgeRoad-',valley='ForgeValley-')
base = pathlib.Path(tempfile.mkdtemp(prefix=prefix[mode]))
shutil.copytree('game', base / 'game', ignore=shutil.ignore_patterns('.godot'))
project = base / 'game/project.godot'
if project.read_text().count('config/name="FarmForge"') != 1:
    raise SystemExit('Could not give the test project a unique identity.')
config = project.read_text().replace('config/name="FarmForge"', 'config/name="' + base.name + '"')
default_size = {'play':'1280x720','trip':'390x844','road':'390x844','valley':'844x390'}.get(mode, '844x390')
size = os.environ.get('SIZE', default_size)
record = mode in ('trip','road') and os.environ.get('MOVIE') == 'yes'
if record:
    # MovieWriter reads the startup window overrides, even with --resolution.
    # Only change the disposable project's capture size, never its design canvas.
    width, height = (int(n) for n in size.split('x'))
    config = config.replace('window_width_override=1280', f'window_width_override={width}')
    config = config.replace('window_height_override=720', f'window_height_override={height}')
    config += '\n[editor]\nmovie_writer/video_quality=0.92\n'
project.write_text(config)
cap = base / 'cap'
cap.mkdir()
godot = os.environ['FARMFORGE_GODOT']
print('Isolated route:', base)
with (base / 'import.log').open('w') as log:
    subprocess.run([godot, '--headless', '--path', str(base / 'game'), '--import'], stdout=log, stderr=log, check=True)
if 'ERROR:' in (base / 'import.log').read_text():
    raise SystemExit('Import errors. Check import.log in the isolated route.')
if mode == 'check':
    inventory = json.loads(pathlib.Path('ASSET_MANIFEST.json').read_text())
    inventory['assets'].extend(json.loads(pathlib.Path('asset_factory/valley/manifest.json').read_text())['assets'])
    (base/'ASSET_MANIFEST.json').write_text(json.dumps(inventory))
    for suite in ['simulation_test','economy','progression','road_test','qa_regressions','asset_test','cargo_test','stations_test']:
        args = [godot, '--headless', '--path', str(base / 'game'), '--script', 'res://tests/' + suite + '.gd']
        result = subprocess.run(args + ['--','--stress'], capture_output=True, text=True, timeout=180)
        output = result.stdout + result.stderr
        (base / (suite + '.log')).write_text(output)
        print(output.strip())
        if result.returncode or 'ERROR:' in output:
            raise SystemExit('Failed suite ' + suite)
    raise SystemExit(0)
args = [godot, '--path', str(base / 'game'), '--resolution', size, '--audio-driver', 'Dummy']
def graphical(argv, name, env=None):
    # Some engine input errors leave a zero exit code. Surface them as failures.
    failed = False
    with (base / (name + '.log')).open('w') as log, subprocess.Popen(
        argv, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True
    ) as game:
        for line in game.stdout:
            print(line, end='')
            log.write(line)
            failed |= 'ERROR:' in line
        if game.wait() or failed:
            raise SystemExit('Failed graphical route ' + name)

if mode == 'play':
    # Check the unwrapped project entry point before the input harness.
    graphical(args + ['--quit-after', '120'], 'startup')
env = dict(os.environ, STATION_CAPTURE=str(cap), PHONE_SIDE=os.environ.get('PHONE_SIDE','59'), PHONE_BOTTOM=os.environ.get('PHONE_BOTTOM','21'), PHONE_TOP=os.environ.get('PHONE_TOP','0'))
extra = []
if mode in ('trip','road'):
    env.update(PHONE_SIDE='0', PHONE_BOTTOM='34', PHONE_TOP='58', PHONE_DENSITY=str(int(size.split('x')[0])/390))
    extra = ['--fixed-fps','30','--disable-vsync','--borderless']
    if record:
        extra += ['--write-movie', str(base / 'field-trip.avi')]
script = {'trip':'res://tests/field_trip.gd','road':'res://tests/road_trip.gd','valley':'res://tests/valley_test.gd','phone':'res://tests/phone_layout.gd'}.get(mode, 'res://tests/stations_' + mode + '.gd')
graphical(args + extra + ['--script', script], mode, env)
if mode in ['play', 'phone', 'trip','road']:
    # Reopen the same isolated save; never delete it to obtain a fresh run.
    env['STATION_RESTORE' if mode == 'play' else 'PHONE_RESTORE'] = 'yes'
    graphical(args + ['--script', script], 'restore', env)
print('Viewport captures:', cap)
PY
