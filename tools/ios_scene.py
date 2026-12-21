"""Apply the original UIKit scene adapter to the generated Godot 4.5.2 project."""
from pathlib import Path
import plistlib
import re


def apply_scene_bridge(export_root: Path, adapter: Path):
    app = export_root / "FarmForge"
    plist = app / "FarmForge-Info.plist"
    info = plistlib.loads(plist.read_bytes())
    info["UIApplicationSceneManifest"] = {
        "UIApplicationSupportsMultipleScenes": False,
        "UISceneConfigurations": {"UIWindowSceneSessionRoleApplication": [{
            "UISceneConfigurationName": "FarmForge",
            "UISceneDelegateClassName": "FarmForgeSceneDelegate",
        }]},
    }
    plist.write_bytes(plistlib.dumps(info))
    cpp, mm = app / "dummy.cpp", app / "dummy.mm"
    if cpp.exists():
        source = cpp.read_text()
        marker = "// FarmForge UIKit scene lifecycle"
        mm.write_text(source + "\n" + marker + "\n" + adapter.read_text())
        cpp.unlink()  # Only the disposable generated export stub is replaced.
    elif not mm.exists() or "@implementation FarmForgeSceneDelegate" not in mm.read_text():
        raise RuntimeError("Unexpected Godot export source stub; refusing an unreviewed patch")
    project = export_root / "FarmForge.xcodeproj/project.pbxproj"
    text = project.read_text()
    text = re.sub(r'(\/\* dummy\.cpp \*\/ = \{isa = PBXFileReference;[^\n]*lastKnownFileType = )sourcecode\.cpp\.cpp', r'\1sourcecode.cpp.objcpp', text)
    text = text.replace("dummy.cpp", "dummy.mm")
    project.write_text(text)
