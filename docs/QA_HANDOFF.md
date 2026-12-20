# Cider Hollow test handoff

Use the official 4.5.2 Compatibility editor. Set FARMFORGE_GODOT to the executable and run from the repository root on macOS.

```sh
"$FARMFORGE_GODOT" --headless --path game --import
python3 asset_factory/validate_assets.py
for suite in simulation_test qa_regressions economy asset_test
do
  "$FARMFORGE_GODOT" --headless --path game --script "res://tests/$suite.gd"
done
SOUNDTRACK=yes JOB=yes bash tools/route.sh
GESTURES=yes SIZE=1340x620 bash tools/route.sh
GESTURES=yes SIZE=1136x640 bash tools/route.sh
```

Each graphical call prints a new directory. The launcher copies the imported game under a unique app name and starts with empty slots. Only its second process reads that run's save. Test screenshots, numbered JPEG frames and timing data go in cap, with restart screenshots separate. The gestures suite deliberately writes an invalid second slot only in this temporary profile and checks that autosave preserves it. Never run against personal slots.

Use `python3 tools/clip.py /path/to/cap output.mp4` with a complete first-process route. The timed portion ends at production. With JOB=yes the test continues after the clip, clicks the mill job, leaves the pickup range, checks worker delivery and verifies the job after restart. SHORT=yes stops after the first sales and menus. BENCH=yes skips repeated JPEG readback. The older --playtest development route uses warps and funds. Keep that route out of progression measurements.

Inspect input logs, the screenshots and the recording. Scripted events exercise bindings and controls, not physical switches or human discovery. Still test a real controller, an iPhone with a cutout, interrupted touches, haptics, first-time play and extended battery/thermal behavior.
