#!/bin/bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="$REPO_ROOT/KroSecret/KroSecret.xcodeproj"
SCHEME="KroSecret"
BUILD_ROOT="$REPO_ROOT/build/ios/unsigned"
DERIVED_DATA="$BUILD_ROOT/DerivedData"
APP="$DERIVED_DATA/Build/Products/Release-iphoneos/KroSecret.app"
IPA="$BUILD_ROOT/KroSecret-XP-Unsigned.ipa"

mkdir -p "$BUILD_ROOT"
STAGING="$(mktemp -d "$BUILD_ROOT/staging.XXXXXX")"
cleanup() {
  rm -rf "$STAGING"
}
trap cleanup EXIT

"$REPO_ROOT/scripts/prepare_ios.sh"

export EXPANDED_CODE_SIGN_IDENTITY="-"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath "$DERIVED_DATA" \
  -arch arm64 \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

[[ -d "$APP" ]] || {
  printf 'ERROR: Xcode completed without producing %s\n' "$APP" >&2
  exit 1
}

mkdir -p "$STAGING/Payload"
ditto "$APP" "$STAGING/Payload/KroSecret.app"
rm -f "$IPA"
(cd "$STAGING" && /usr/bin/zip -qry "$IPA" Payload)

"$REPO_ROOT/scripts/verify_ipa.sh" "$IPA"
printf 'Unsigned IPA created: %s\n' "$IPA"
printf 'This artifact is not installable on an iPhone until it is signed.\n'
