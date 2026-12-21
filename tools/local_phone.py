#!/usr/bin/env python3
"""Direct local Xcode readiness. Installation requires explicit phone-ready flags.
All identifiers, provisioning details and command output stay under ignored build/.
No signing service, credential export or paid enrollment workflow is used.
"""
import argparse
import datetime as dt
import fnmatch
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess as sp
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
STATE = BUILD / "local-phone-state.json"
PROJECT = BUILD / "ios/FarmForge.xcodeproj"
SIGNED = BUILD / "PhoneSigned/Build/Products/Debug-iphoneos/FarmForge.app"
UNSIGNED = BUILD / "DerivedData/Build/Products/Debug-iphoneos/FarmForge.app"
BUNDLE = "org.farmforge.personal"


def output(*args):
    return sp.check_output(args, cwd=ROOT, stderr=sp.DEVNULL)


def run(args, log, timeout=900):
    with (BUILD / log).open("w") as stream:
        return sp.run(args, cwd=ROOT, stdout=stream, stderr=stream, timeout=timeout).returncode


def save(state):
    STATE.write_text(json.dumps(state, indent=2))
    STATE.chmod(0o600)


def identity():
    identities = output("security", "find-identity", "-v", "-p", "codesigning")
    valid = set(re.findall(rb'([A-Fa-f0-9]{40}) "Apple Development:', identities))
    # Select the existing unique valid identity; never create/import a key.
    pems = output("security", "find-certificate", "-a", "-c", "Apple Development:", "-p")
    found = {}
    for pem in re.findall(rb"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", pems, re.S):
        info = sp.check_output(["openssl", "x509", "-noout", "-sha1", "-fingerprint", "-subject", "-nameopt", "RFC2253"], input=pem + b"\n", stderr=sp.DEVNULL)
        for fingerprint in valid:
            if fingerprint.upper() in info.replace(b":", b"").upper():
                teams = re.findall(rb"\bOU=([A-Z0-9]{10})\b", info)
                if teams:
                    found[fingerprint.decode()] = teams[0].decode()
    if len(found) != 1:
        raise SystemExit("Select the existing authorized development identity in local Xcode; automatic selection is ambiguous or unavailable.")
    fingerprint, team = next(iter(found.items()))
    return fingerprint, team


def decode_profile(path):
    return plistlib.loads(output("security", "cms", "-D", "-i", str(path)))


def profiles(team, fingerprint):
    result = []
    for directory in [Path.home() / "Library/MobileDevice/Provisioning Profiles", Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"]:
        for path in directory.glob("*.mobileprovision"):
            try:
                profile = decode_profile(path)
                ent = profile.get("Entitlements", {})
                valid = profile["ExpirationDate"].replace(tzinfo=dt.timezone.utc) > dt.datetime.now(dt.timezone.utc)
                certificates = {hashlib.sha1(c).hexdigest().upper() for c in profile.get("DeveloperCertificates", [])}
                if valid and team in profile.get("TeamIdentifier", []) and ent.get("get-task-allow") and fingerprint.upper() in certificates and fnmatch.fnmatchcase(team + "." + BUNDLE, ent.get("application-identifier", "")):
                    result.append(profile)
            except (OSError, ValueError, KeyError, sp.CalledProcessError):
                continue
    return result


def devices():
    path = BUILD / "local-phone-devices.json"
    if run(["xcrun", "devicectl", "list", "devices", "--json-output", str(path)], "local-phone-devices.log", 30):
        raise SystemExit("Cannot read local phone availability. Unlock/pair the phone in Xcode when ready.")
    path.chmod(0o600)
    return json.loads(path.read_text()).get("result", {}).get("devices", [])


def validate(app, team, phone=None, fingerprint=None):
    if not app.is_dir() or run(["codesign", "--verify", "--deep", "--strict", str(app)], "local-phone-signature.log", 30):
        raise ValueError("No valid development-signed app bundle")
    embedded = app / "embedded.mobileprovision"
    if not embedded.exists():
        raise ValueError("No embedded iPhone development provisioning profile")
    profile = decode_profile(embedded)
    ent = profile.get("Entitlements", {})
    if fingerprint and fingerprint.upper() not in {hashlib.sha1(c).hexdigest().upper() for c in profile.get("DeveloperCertificates", [])}:
        raise ValueError("Existing signing certificate is not permitted by the profile")
    if profile["ExpirationDate"].replace(tzinfo=dt.timezone.utc) <= dt.datetime.now(dt.timezone.utc):
        raise ValueError("Development provisioning profile expired")
    if team not in profile.get("TeamIdentifier", []) or not ent.get("get-task-allow") or not fnmatch.fnmatchcase(team + "." + BUNDLE, ent.get("application-identifier", "")):
        raise ValueError("Profile does not permit this development app/team")
    info = plistlib.loads((app / "Info.plist").read_bytes())
    if info.get("CFBundleIdentifier") != BUNDLE or 1 not in info.get("UIDeviceFamily", []):
        raise ValueError("App is not configured for the expected iPhone bundle")
    signed_ent = plistlib.loads(output("codesign", "-d", "--entitlements", ":-", str(app)))
    if signed_ent.get("com.apple.developer.team-identifier") != team or signed_ent.get("application-identifier") != team + "." + BUNDLE:
        raise ValueError("Signature entitlements differ from the app/team")
    if phone is not None:
        udid = phone.get("hardwareProperties", {}).get("udid")
        if not udid or udid not in profile.get("ProvisionedDevices", []):
            raise ValueError("Profile does not include the selected physical iPhone")
        os_version = phone.get("deviceProperties", {}).get("osVersionNumber", "0")
        version = lambda v: tuple(int(x) for x in re.findall(r"\d+", str(v))[:2])
        if version(os_version) < version(info.get("MinimumOSVersion", "15.0")):
            raise ValueError("Selected iPhone OS is older than the build minimum")
    return {"version": info.get("CFBundleShortVersionString"), "build": info.get("CFBundleVersion"), "profile_expiry": profile["ExpirationDate"].isoformat(), "device_count": len(profile.get("ProvisionedDevices", []))}


def clean_generated_finder_metadata():
    # Apple QA1940: only generated product FinderInfo/resource forks are removed.
    # Quarantine, keychain material, source files and other attributes stay intact.
    if SIGNED.exists():
        for path in [SIGNED, *SIGNED.rglob("*")]:
            if path.is_symlink():
                continue
            names = output("xattr", str(path)).decode().splitlines()
            for name in ["com.apple.FinderInfo", "com.apple.ResourceFork"]:
                if name in names:
                    output("xattr", "-d", name, str(path))


def stage_signed():
    # A private nonsynced copy avoids Finder metadata reappearing after CodeSign.
    cache = Path.home() / "Library/Developer/FarmForgePhoneReady"
    cache.mkdir(parents=True, exist_ok=True)
    cache.chmod(0o700)
    folder = Path(tempfile.mkdtemp(prefix="verified-", dir=cache))
    staged = folder / "FarmForge.app"
    if run(["ditto", "--norsrc", "--qtn", str(SIGNED), str(staged)], "local-phone-stage.log", 60):
        raise ValueError("Could not stage the signed generated app")
    return staged


def signed_build(team, fingerprint, profile=None, phone=None, provision=False):
    clean_generated_finder_metadata()
    manual = profile is not None and not profile.get("IsXcodeManaged", False)
    args = ["xcodebuild", "-project", str(PROJECT), "-scheme", "FarmForge", "-configuration", "Debug", "-destination", "id=" + phone["hardwareProperties"]["udid"] if phone else "generic/platform=iOS", "-derivedDataPath", str(BUILD / "PhoneSigned"), "-jobs", "2", "CODE_SIGNING_ALLOWED=YES", "DEVELOPMENT_TEAM=" + team, "CODE_SIGN_IDENTITY=" + (fingerprint if manual else "Apple Development")]
    if manual:
        args += ["CODE_SIGN_STYLE=Manual", "PROVISIONING_PROFILE_SPECIFIER=" + profile["UUID"]]
    else:
        args += ["CODE_SIGN_STYLE=Automatic"]
    if provision:
        args += ["-allowProvisioningUpdates", "-allowProvisioningDeviceRegistration"]
    return run(args + ["build"], "local-phone-signed-build.log")


def prepare():
    if sp.run(["git", "diff", "--quiet", "HEAD", "--", "game"], cwd=ROOT).returncode or output("git", "ls-files", "--others", "--exclude-standard", "game").strip():
        raise SystemExit("Review/commit the intended game source before preparation; unrelated files are preserved.")
    if run(["tools/native.sh"], "local-phone-prepare.log"):
        raise SystemExit("Local export/build failed. Inspect ignored build/local-phone-prepare.log.")
    info = plistlib.loads((UNSIGNED / "Info.plist").read_bytes())
    if info.get("CFBundleIdentifier") != BUNDLE or 1 not in info.get("UIDeviceFamily", []):
        raise SystemExit("The as-built bundle is not eligible for iPhone; inspect local Xcode output.")
    fingerprint, team = identity()
    available = profiles(team, fingerprint)
    state = {"source_commit": output("git", "rev-parse", "HEAD").decode().strip(), "game_tree": output("git", "rev-parse", "HEAD:game").decode().strip(), "unsigned_app": str(UNSIGNED.relative_to(ROOT)), "signed_app": None, "status": "unsigned-ready", "install_performed": False, "version": info.get("CFBundleShortVersionString"), "build": info.get("CFBundleVersion")}
    profile = max(available, key=lambda p: p["ExpirationDate"]) if available else None
    result = signed_build(team, fingerprint, profile=profile)
    if result == 0:
        staged = stage_signed()
        state["signed_app"] = str(staged)
        state["signature"] = validate(staged, team, fingerprint=fingerprint)
        state["status"] = "development-signed; phone eligibility still requires selected-device check"
    else:
        state["signing_blocker"] = "No matching installed provisioning profile" if not available else "Xcode signing failed; inspect local-phone-signed-build.log"
    known = devices()
    physical = [p for p in known if p.get("hardwareProperties", {}).get("deviceType") == "iPhone" and p.get("hardwareProperties", {}).get("reality") == "physical"]
    if len(physical) == 1:
        state["expected_phone"] = {"name": physical[0].get("deviceProperties", {}).get("name"), "udid": physical[0].get("hardwareProperties", {}).get("udid")}
        if state["signed_app"]:
            try:
                validate(Path(state["signed_app"]), team, physical[0], fingerprint)
                state["cached_phone_profile_eligible"] = True
            except ValueError:
                state["cached_phone_profile_eligible"] = False
    save(state)
    connected = sum(p.get("connectionProperties", {}).get("tunnelState") == "connected" for p in physical)
    print("Unsigned local iOS export/build ready.")
    print("Existing matching local development profiles:", len(available), "connected phones:", connected)
    print("Signing status:", state["status"])
    if state.get("signing_blocker"):
        print("Remaining:", state["signing_blocker"])
    print("No installation performed. Private state/logs are under ignored build/.")


def reachable_phone(phone):
    # CoreDevice tunnels may close between commands even over a paired USB link.
    connection = phone.get("connectionProperties", {})
    return connection.get("pairingState") == "paired" and (connection.get("tunnelState") == "connected" or connection.get("transportType") == "wired")


def install(name):
    state = json.loads(STATE.read_text())
    if output("git", "rev-parse", "HEAD:game").decode().strip() != state["game_tree"] or sp.run(["git", "diff", "--quiet", "HEAD", "--", "game"], cwd=ROOT).returncode:
        raise SystemExit("Game source changed; rerun prepare and verify before installation.")
    matches = [p for p in devices() if p.get("deviceProperties", {}).get("name") == name and p.get("hardwareProperties", {}).get("deviceType") == "iPhone" and p.get("hardwareProperties", {}).get("reality") == "physical" and reachable_phone(p)]
    if len(matches) != 1:
        raise SystemExit("The exact named physical iPhone must be uniquely connected, trusted and unlocked. No other device selected.")
    phone = matches[0]
    expected = state.get("expected_phone")
    if expected and (name != expected["name"] or phone.get("hardwareProperties", {}).get("udid") != expected["udid"]):
        raise SystemExit("This is a different physical phone from the prepared handoff. Confirm the intended target before changing devices.")
    details = BUILD / "local-phone-details.json"
    if run(["xcrun", "devicectl", "device", "info", "details", "--device", phone["identifier"], "--json-output", str(details)], "local-phone-details.log", 30):
        raise SystemExit("Unlock/trust the selected iPhone in Xcode before proceeding. No install attempted.")
    def mode_values(value):
        if isinstance(value, dict):
            for key, child in value.items():
                if key == "developerModeStatus":
                    yield child
                yield from mode_values(child)
        elif isinstance(value, list):
            for child in value:
                yield from mode_values(child)
    mode = list(mode_values(json.loads(details.read_text())))
    if "disabled" in mode:
        raise SystemExit("Enable/confirm Developer Mode on the selected iPhone, restart it if asked, then retry. No installation performed.")
    if "enabled" not in mode:
        raise SystemExit("Developer Mode could not be verified from local device details. Inspect the selected phone in Xcode; no install attempted.")
    fingerprint, team = identity()
    staged = Path(state["signed_app"]) if state.get("signed_app") else None
    try:
        if staged is None:
            raise ValueError("No prepared signed app")
        state["signature"] = validate(staged, team, phone, fingerprint)
    except (ValueError, OSError, sp.CalledProcessError):
        available = profiles(team, fingerprint)
        eligible = [p for p in available if phone.get("hardwareProperties", {}).get("udid") in p.get("ProvisionedDevices", [])]
        profile = max(eligible, key=lambda p: p["ExpirationDate"]) if eligible else None
        if signed_build(team, fingerprint, profile=profile, phone=phone, provision=profile is None):
            raise SystemExit("Xcode needs owner provisioning/account/Apple approval. Stop at the normal prompt; inspect ignored local-phone-signed-build.log. No install attempted.")
        staged = stage_signed()
        state["signature"] = validate(staged, team, phone, fingerprint)
        state["signed_app"] = str(staged)
    if (state["signature"]["version"], state["signature"]["build"]) != (state["version"], state["build"]):
        raise SystemExit("Signed bundle version differs from the prepared build. No install attempted.")
    state["status"] = "development-signed; selected phone eligible"
    save(state)
    # Revalidate presence immediately before touching only the selected device.
    if not any(p["identifier"] == phone["identifier"] and reachable_phone(p) for p in devices()):
        raise SystemExit("Selected phone disconnected before install; signed build retained.")
    if run(["xcrun", "devicectl", "device", "install", "app", "--device", phone["identifier"], str(staged), "--json-output", str(BUILD / "local-phone-install.json")], "local-phone-install.log", 180):
        raise SystemExit("Installation did not confirm success. Check selected-device installed apps before retrying; see private install log.")
    state["install_performed"] = True
    save(state)
    if run(["xcrun", "devicectl", "device", "process", "launch", "--device", phone["identifier"], "--terminate-existing", BUNDLE, "--json-output", str(BUILD / "local-phone-launch.json")], "local-phone-launch.log", 60):
        raise SystemExit("App installed; launch needs owner trust/Developer Mode action. Do not reinstall blindly.")
    launch = json.loads((BUILD / "local-phone-launch.json").read_text())
    pid = launch.get("result", {}).get("process", {}).get("processIdentifier")
    time.sleep(2)
    check_path = BUILD / "local-phone-running.json"
    if not pid or run(["xcrun", "devicectl", "device", "info", "processes", "--device", phone["identifier"], "--filter", "processIdentifier == " + str(pid), "--json-output", str(check_path)], "local-phone-running.log", 30):
        raise SystemExit("App installed; persistent startup could not be verified. Inspect launch/process logs before retrying.")
    running = json.loads(check_path.read_text()).get("result", {}).get("runningProcesses", [])
    if not any(p.get("processIdentifier") == pid for p in running):
        raise SystemExit("Installed app exited during startup. Inspect its console/crash report; do not reinstall blindly.")
    state["launch_performed"] = True
    state["live_process_verified"] = True
    save(state)
    print("Installed and launched the verified development build on the exact named iPhone; live process verified. Physical gameplay checks still remain.")


def main():
    os.umask(0o077)
    BUILD.mkdir(exist_ok=True)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["prepare", "status", "install"])
    parser.add_argument("--device-name")
    parser.add_argument("--confirmed-phone-ready", action="store_true")
    args = parser.parse_args()
    if args.action == "prepare":
        prepare()
    elif args.action == "status":
        state = json.loads(STATE.read_text())
        print("Build status:", state["status"], "installation performed:", state["install_performed"])
    else:
        if not args.confirmed_phone_ready or not args.device_name:
            parser.error("install requires --confirmed-phone-ready and the user's exact --device-name")
        install(args.device_name)


if __name__ == "__main__":
    main()
