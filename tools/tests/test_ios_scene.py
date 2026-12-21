import importlib.util
from pathlib import Path
import plistlib
import tempfile
import unittest

TOOLS = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("ios_scene", TOOLS / "ios_scene.py")
bridge = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bridge)


class SceneExportTests(unittest.TestCase):
    def test_export_preserves_plugins_and_is_idempotent(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            app = root / "FarmForge"
            project = root / "FarmForge.xcodeproj"
            app.mkdir(); project.mkdir()
            original = {"CFBundleIdentifier": "org.farmforge.personal", "UISupportedInterfaceOrientations": ["UIInterfaceOrientationLandscapeLeft"]}
            plist = app / "FarmForge-Info.plist"
            plist.write_bytes(plistlib.dumps(original))
            (app / "dummy.cpp").write_text("void godot_apple_embedded_plugins_initialize() {}\n")
            pbx = project / "project.pbxproj"
            pbx.write_text('ABC /* dummy.cpp */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.cpp.cpp; path = dummy.cpp; };\n/* dummy.cpp in Sources */\n')
            adapter = TOOLS.parent / "native/ios_scene.mm"
            bridge.apply_scene_bridge(root, adapter)
            first = (app / "dummy.mm").read_bytes()
            bridge.apply_scene_bridge(root, adapter)
            self.assertEqual(first, (app / "dummy.mm").read_bytes())
            self.assertEqual(first.count(b"@implementation FarmForgeSceneDelegate"), 1)
            self.assertIn(b"godot_apple_embedded_plugins_initialize", first)
            self.assertFalse((app / "dummy.cpp").exists())
            info = plistlib.loads(plist.read_bytes())
            self.assertEqual(info["CFBundleIdentifier"], original["CFBundleIdentifier"])
            self.assertEqual(info["UISupportedInterfaceOrientations"], original["UISupportedInterfaceOrientations"])
            manifest = info["UIApplicationSceneManifest"]
            self.assertFalse(manifest["UIApplicationSupportsMultipleScenes"])
            self.assertEqual(manifest["UISceneConfigurations"]["UIWindowSceneSessionRoleApplication"][0]["UISceneDelegateClassName"], "FarmForgeSceneDelegate")
            self.assertIn("sourcecode.cpp.objcpp", pbx.read_text())
            self.assertNotIn("dummy.cpp", pbx.read_text())


if __name__ == "__main__":
    unittest.main()
