"""Export locally without storing Apple team details in tracked configuration.
Set FARMFORGE_GODOT to a Godot editor executable and FARMFORGE_APPLE_TEAM to
an authorized local team. Requires official matching iOS export templates.
"""
import os
from pathlib import Path
import subprocess
import sys
sys.dont_write_bytecode = True
from ios_scene import apply_scene_bridge

root = Path(__file__).resolve().parents[1]
godot = os.environ.get("FARMFORGE_GODOT", "godot")
team = os.environ.get("FARMFORGE_APPLE_TEAM", "")
if len(team) != 10 or not team.isalnum():
    raise SystemExit("Set FARMFORGE_APPLE_TEAM to your local 10-character team.")
preset = root / "game/export_presets.cfg"
original = preset.read_text()
output = root / "build/ios/FarmForge.zip"
output.parent.mkdir(parents=True, exist_ok=True)
try:
    preset.write_text(original.replace('application/app_store_team_id=""',
                                       f'application/app_store_team_id="{team}"'))
    result = subprocess.run([godot, "--headless", "--path", str(root / "game"),
                             "--export-debug", "iOS", str(output)])
finally:
    preset.write_text(original)
if result.returncode == 0:
    apply_scene_bridge(output.parent, root / "native/ios_scene.mm")
raise SystemExit(result.returncode)
