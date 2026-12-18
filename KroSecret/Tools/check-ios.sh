#!/bin/bash
# Run from a Mac with Xcode selected. Uses an ad-hoc simulator signature only.
set -euo pipefail
cd "$(dirname "$0")/.."
arch=$(uname -m)
xcodebuild -project KroSecret.xcodeproj -target KroSecret -configuration Debug \
  -sdk iphonesimulator ARCHS="$arch" ONLY_ACTIVE_ARCH=YES \
  CODE_SIGNING_ALLOWED=NO SYMROOT="$PWD/build" build
