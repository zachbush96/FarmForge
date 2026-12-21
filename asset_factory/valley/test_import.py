"""CC0-1.0. Copy only this kit into a disposable Godot project. Never open the game."""

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import sys

KIT = Path(__file__).resolve().parent
ROOT = KIT.parents[1]


def invoke(project, args):
    startup = None
    if sys.platform == "win32":
        startup = subprocess.STARTUPINFO()
        startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
        startup.wShowWindow = subprocess.SW_HIDE
    run = subprocess.run(
        args,
        cwd=project,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        encoding="utf8",
        errors="replace",
        timeout=120,
        startupinfo=startup,
    )
    print(run.stdout[-230:])
    if run.returncode or "ERROR:" in run.stdout or "SCRIPT ERROR" in run.stdout:
        print("\n".join(line for line in run.stdout.splitlines() if "ERROR" in line or "WARNING" in line))
        if (project / "result.json").exists():
            print((project / "result.json").read_text())
        raise RuntimeError("Godot failed or logged errors")


def test(godot, headless):
    manifest = json.loads((KIT / "manifest.json").read_text())
    with tempfile.TemporaryDirectory(prefix="ff025-") as tmp:
        project = Path(tmp)
        (project / "project.godot").write_text(
            'config_version=5\n[application]\nconfig/name="ValleyKitProbe"\n'
            '[rendering]\nrenderer/rendering_method="gl_compatibility"\n'
            'renderer/rendering_method.mobile="gl_compatibility"\n'
        )
        for a in manifest["assets"]:
            name = Path(a["path"])
            if name.parent.as_posix() != "game/assets/valley" or name.suffix != ".glb":
                raise ValueError(name)
            (project / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(ROOT / name, project / name)
        for name in ("manifest.json", "probe.gd"):
            shutil.copyfile(KIT / name, project / name)
        base = [
            godot,
            "--path",
            str(project),
            "--rendering-method",
            "gl_compatibility",
            "--audio-driver",
            "Dummy",
            "--log-file",
            str(project / "engine.log"),
        ]
        invoke(project, base + ["--headless", "--import"])
        mode = ["--headless"] if headless else ["--resolution", "160x160"]
        invoke(project, base + mode + ["--script", "res://probe.gd"])
        report = json.loads((project / "result.json").read_text())
        if not report["engine"].startswith("4.5.2-") or report["passed"] != 8:
            raise ValueError(report)
        if not headless and report["rendering_method"] != "gl_compatibility":
            raise ValueError(report)
        report["mode"] = "headless" if headless else "graphical"
        report["import_exit_code"] = report["probe_exit_code"] = 0
        for a, result in zip(manifest["assets"], report["results"], strict=True):
            if a["id"] != result["id"] or a["sha256"] != result["sha256"] or result["errors"]:
                raise ValueError(result)
            a["compatibility"] = dict(
                engine=report["engine"],
                method="gl_compatibility",
                mode=report["mode"],
                import_and_instantiation="pass",
                report="asset_factory/valley/reports/godot.json",
            )
        for path, obj in [(KIT / "reports/godot.json", report), (KIT / "manifest.json", manifest)]:
            path.write_text(json.dumps(obj, indent=2) + "\n", encoding="utf8", newline="\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("godot", help="Absolute path to Godot 4.5.2")
    parser.add_argument("--headless", action="store_true", help="Use the dummy display for the probe")
    opts = parser.parse_args()
    test(opts.godot, opts.headless)
