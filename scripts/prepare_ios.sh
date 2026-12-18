#!/bin/bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$REPO_ROOT/KroSecret/KroSecret.xcodeproj"
SCHEME="KroSecret"

fail() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

for command in xcodebuild lipo python3 git; do
  command -v "$command" >/dev/null 2>&1 || fail "Required command not found: $command"
done

[[ -d "$PROJECT" ]] || fail "Xcode project not found: $PROJECT"
[[ -f "$REPO_ROOT/KroSecret/KroSecret.xcodeproj/xcshareddata/xcschemes/$SCHEME.xcscheme" ]] ||
  fail "Shared Xcode scheme not found: $SCHEME"
for script in prepare_ios build_unsigned_ipa build_signed_ipa verify_ipa; do
  [[ -x "$REPO_ROOT/scripts/$script.sh" ]] ||
    fail "Build script is missing or not executable: scripts/$script.sh"
done
[[ -f "$REPO_ROOT/KroSecret/Tools/embed.sh" && -x "$REPO_ROOT/KroSecret/Tools/test.sh" ]] ||
  fail "Project build or test scripts are missing or not executable"
[[ -f "$REPO_ROOT/KroSecret/Vendor/Python.xcframework/build/utils.sh" ]] ||
  fail "Bundled Python build utilities are missing"
[[ -f "$REPO_ROOT/KroSecret/Vendor/packages/telethon/__init__.py" ]] ||
  fail "Bundled Telethon package is missing"

for framework in Python LiveKitWebRTC; do
  case "$framework" in
    Python)
      binary="$REPO_ROOT/KroSecret/Vendor/Python.xcframework/ios-arm64/Python.framework/Python"
      ;;
    LiveKitWebRTC)
      binary="$REPO_ROOT/KroSecret/Vendor/LiveKitWebRTC.xcframework/ios-arm64/LiveKitWebRTC.framework/LiveKitWebRTC"
      ;;
  esac
  [[ -f "$binary" ]] || fail "iOS device framework binary is missing: $binary"
  lipo -archs "$binary" | tr ' ' '\n' | grep -qx arm64 ||
    fail "$framework device framework does not contain ARM64"
done

python3 - "$REPO_ROOT/KroSecret/Config/Info.plist" "$REPO_ROOT/KroSecret/KroSecret.xcodeproj/project.pbxproj" <<'PY'
import plistlib
import sys
from pathlib import Path

info_path, project_path = map(Path, sys.argv[1:])
info = plistlib.loads(info_path.read_bytes())
project = project_path.read_text()
if not info.get("NSMicrophoneUsageDescription"):
    raise SystemExit("ERROR: NSMicrophoneUsageDescription is missing")
if info.get("NSHumanReadableCopyright") != "Dev @krofullpower":
    raise SystemExit("ERROR: Developer credit was changed")
if "dev.krofullpower.KroSecret" not in project:
    raise SystemExit("ERROR: Expected bundle identifier is missing")
if "IPHONEOS_DEPLOYMENT_TARGET = \"16.0\"" not in project:
    raise SystemExit("ERROR: Minimum iOS version must remain 16.0")
if "CLANG_CXX_LANGUAGE_STANDARD = \"c++17\"" not in project:
    raise SystemExit("ERROR: C++17 is not configured")
if "TARGETED_DEVICE_FAMILY = \"1\"" not in project:
    raise SystemExit("ERROR: The app must remain iPhone-only")
PY

if git -C "$REPO_ROOT" ls-files |
  grep -E '(^|/)(Local\.xcconfig|[^/]*\.session[^/]*|[^/]*\.(p12|p8|mobileprovision))$'; then
  fail "A local credential, session, certificate, or provisioning profile is tracked"
fi

if git -C "$REPO_ROOT" grep -I -n -E \
  -e '-----BEGIN (RSA|EC|OPENSSH|PRIVATE) KEY-----' \
  -e 'APP_STORE_CONNECT_PRIVATE_KEY[[:space:]]*=' -- .; then
  fail "A private signing key appears in tracked source"
fi

XCODE_LIST="$(xcodebuild -list -project "$PROJECT")"
grep -Fq "$SCHEME" <<<"$XCODE_LIST" ||
  fail "Xcode did not discover the shared $SCHEME scheme"

printf 'Project validation passed. Xcode: %s\n' "$(xcodebuild -version | tr '\n' ' ')"
