#!/bin/bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  printf 'Usage: %s path/to/app.ipa\n' "$0" >&2
  exit 2
fi

IPA="$1"
[[ -f "$IPA" ]] || {
  printf 'ERROR: IPA file not found: %s\n' "$IPA" >&2
  exit 1
}

for command in unzip plutil lipo; do
  command -v "$command" >/dev/null 2>&1 || {
    printf 'ERROR: Required verification command not found: %s\n' "$command" >&2
    exit 1
  }
done

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

unzip -tqq "$IPA"
unzip -q "$IPA" -d "$TMP_DIR"
APP="$TMP_DIR/Payload/KroSecret.app"
[[ -d "$APP" ]] || {
  printf 'ERROR: IPA does not contain Payload/KroSecret.app\n' >&2
  exit 1
}
[[ -f "$APP/Info.plist" ]] || {
  printf 'ERROR: Application Info.plist is missing\n' >&2
  exit 1
}
plutil -lint "$APP/Info.plist"

EXECUTABLE="$(plutil -extract CFBundleExecutable raw -o - "$APP/Info.plist")"
[[ -n "$EXECUTABLE" && -x "$APP/$EXECUTABLE" ]] || {
  printf 'ERROR: Application executable is missing or not executable\n' >&2
  exit 1
}
lipo -archs "$APP/$EXECUTABLE" | tr ' ' '\n' | grep -qx arm64 || {
  printf 'ERROR: Application executable does not contain ARM64\n' >&2
  exit 1
}

BUNDLE_ID="$(plutil -extract CFBundleIdentifier raw -o - "$APP/Info.plist")"
[[ "$BUNDLE_ID" == "dev.krofullpower.KroSecret" ]] || {
  printf 'ERROR: Unexpected bundle identifier: %s\n' "$BUNDLE_ID" >&2
  exit 1
}
MICROPHONE_DESCRIPTION="$(plutil -extract NSMicrophoneUsageDescription raw -o - "$APP/Info.plist")"
[[ -n "$MICROPHONE_DESCRIPTION" ]] || {
  printf 'ERROR: Microphone permission description is missing\n' >&2
  exit 1
}

[[ -x "$APP/Frameworks/Python.framework/Python" ]] || {
  printf 'ERROR: Embedded Python framework is missing\n' >&2
  exit 1
}
[[ -x "$APP/Frameworks/LiveKitWebRTC.framework/LiveKitWebRTC" ]] || {
  printf 'ERROR: Embedded LiveKitWebRTC framework is missing\n' >&2
  exit 1
}
[[ -d "$APP/python/lib/python3.14" ]] || {
  printf 'ERROR: Embedded Python 3.14 runtime is missing\n' >&2
  exit 1
}
[[ -f "$APP/python/lib/python3.14/site-packages/telethon/__init__.py" ]] || {
  printf 'ERROR: Embedded Telethon package is missing\n' >&2
  exit 1
}
for package in rsa pyaes pyasn1; do
  [[ -f "$APP/python/lib/python3.14/site-packages/$package/__init__.py" ]] || {
    printf 'ERROR: Embedded Python dependency is missing: %s\n' "$package" >&2
    exit 1
  }
done
[[ -x "$APP/Frameworks/_ssl.framework/_ssl" ]] || {
  printf 'ERROR: Embedded Python SSL extension framework is missing\n' >&2
  exit 1
}
[[ -f "$APP/app/telegram_voice.py" ]] || {
  printf 'ERROR: Embedded Telegram integration is missing\n' >&2
  exit 1
}
for asset in index.html bank.js profiles.js console.js engine.js; do
  [[ -f "$APP/Web/$asset" ]] || {
    printf 'ERROR: Embedded interface or audio engine asset is missing: %s\n' "$asset" >&2
    exit 1
  }
done

if [[ "${REQUIRE_SIGNATURE:-0}" == "1" ]]; then
  [[ -f "$APP/_CodeSignature/CodeResources" ]] || {
    printf 'ERROR: Signed IPA has no application code signature\n' >&2
    exit 1
  }
  [[ -f "$APP/embedded.mobileprovision" ]] || {
    printf 'ERROR: Ad Hoc provisioning profile is missing from the app\n' >&2
    exit 1
  }
  codesign --verify --deep --strict --verbose=2 "$APP"
elif [[ -f "$APP/_CodeSignature/CodeResources" ]]; then
  codesign --verify --deep --strict --verbose=2 "$APP"
else
  printf 'Note: IPA is structurally valid but unsigned; it cannot be installed on a device.\n'
fi

printf 'IPA verification passed: %s\n' "$IPA"
