#!/bin/bash
# Local unsigned build only. Keep team IDs and tool output out of terminal logs.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
if [[ -z "${FARMFORGE_GODOT:-}" ]]; then
  FARMFORGE_GODOT="$(command -v godot || echo "$HOME/Applications/FarmForgeTools/Godot.app/Contents/MacOS/Godot")"
fi
export FARMFORGE_GODOT
[[ "$("$FARMFORGE_GODOT" --version)" == 4.5.2.* ]] || { echo 'Set FARMFORGE_GODOT to Godot 4.5.2.' >&2; exit 1; }
if [[ -z "${FARMFORGE_APPLE_TEAM:-}" ]]; then
  FARMFORGE_APPLE_TEAM="$(python3 - <<'PY'
import re, subprocess as sp
def read(*cmd, data=None):
    return sp.check_output(cmd,input=data)
identities = read("security","find-identity","-v","-p","codesigning")
valid = set(re.findall(rb'([A-Fa-f0-9]{40}) "Apple Development:', identities,re.I))
certs = read("security","find-certificate","-a","-c","Apple Development:","-p")
teams = set()
for cert in re.findall(rb"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", certs, re.S):
    info = read("openssl","x509","-noout","-sha1","-fingerprint","-subject","-nameopt","RFC2253",data=cert+b"\n")
    if any(key.upper() in info.replace(b":",b"").upper() for key in valid):
        teams.update(re.findall(rb"\bOU=([A-Z0-9]{10})\b",info))
if len(teams)!=1:
    raise SystemExit("Set FARMFORGE_APPLE_TEAM locally to select your authorized team.")
print(teams.pop().decode())
PY
)"
fi
export FARMFORGE_APPLE_TEAM
[[ "${1:-}" != "--check" ]] || { echo 'Godot and team selection ready.'; exit 0; }
mkdir -p build/ios
trap 'echo "Native step failed. Inspect the private logs under build/ locally." >&2' ERR
python3 tools/export_ios.py > build/native-export.log 2>&1
xcodebuild -project build/ios/FarmForge.xcodeproj -scheme FarmForge \
  -configuration Debug -destination 'generic/platform=iOS' -jobs 2 \
  -derivedDataPath "$PWD/build/DerivedData" CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO build > build/native-build.log 2>&1
test -x build/DerivedData/Build/Products/Debug-iphoneos/FarmForge.app/FarmForge
echo 'Unsigned generic iOS application built.'
