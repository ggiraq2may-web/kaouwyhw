#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -f "$tmp/rack" "$tmp/bus" "$tmp/chain" "$tmp/spill" "$tmp/measured" "$tmp/capture" && rmdir "$tmp"' EXIT
for pair in audio:rack capture:capture bus:bus chain:chain spillover:spill measured:measured; do
  "${CXX:-c++}" -O2 -Wall -Wextra -std=c++17 "Tests/${pair%:*}.cpp" -o "$tmp/${pair#*:}"
  "$tmp/${pair#*:}"
done
export PYTHONDONTWRITEBYTECODE=1
export PYTHONPATH="$PWD/app:$PWD/Vendor/packages:${PYTHONPATH:-}"
python3 -m unittest discover -s Tests -v
python3 Tests/project.py
KRO_CAPTURE="$tmp/capture" python3 Tests/loopback.py
python3 Tests/transport.py
python3 Tools/preview.py
python3 Tests/interface.py
