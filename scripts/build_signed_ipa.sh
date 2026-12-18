#!/bin/bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$REPO_ROOT/KroSecret/KroSecret.xcodeproj"
SCHEME="KroSecret"
BUILD_ROOT="$REPO_ROOT/build/ios/signed"
RAW_IPA_DIR="$BUILD_ROOT/export"
IPA="$BUILD_ROOT/KroSecret-XP-Signed.ipa"

command -v xcode-project >/dev/null 2>&1 || {
  printf 'ERROR: Codemagic xcode-project CLI is required for profile-based signing.\n' >&2
  exit 1
}

"$REPO_ROOT/scripts/prepare_ios.sh"
[[ -f "$HOME/export_options.plist" ]] || {
  printf 'ERROR: Export options are missing; run xcode-project use-profiles first.\n' >&2
  exit 1
}
mkdir -p "$RAW_IPA_DIR"
find "$RAW_IPA_DIR" -maxdepth 1 -type f -name '*.ipa' -delete
rm -f "$IPA"
xcode-project build-ipa \
  --project "$PROJECT" \
  --scheme "$SCHEME" \
  --config Release \
  --archive-directory "$BUILD_ROOT/archive" \
  --ipa-directory "$RAW_IPA_DIR" \
  --export-options-plist "$HOME/export_options.plist" \
  --clean

SOURCE_IPA="$(find "$RAW_IPA_DIR" -maxdepth 1 -type f -name '*.ipa' -print -quit)"
[[ -n "$SOURCE_IPA" && -f "$SOURCE_IPA" ]] || {
  printf 'ERROR: Codemagic did not produce an IPA in %s\n' "$RAW_IPA_DIR" >&2
  exit 1
}

cp "$SOURCE_IPA" "$IPA"
REQUIRE_SIGNATURE=1 "$REPO_ROOT/scripts/verify_ipa.sh" "$IPA"
printf 'Ad Hoc signed IPA created: %s\n' "$IPA"
