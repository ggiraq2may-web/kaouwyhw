#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -f "$tmp/preview.o" "$tmp/preview.wasm" && rmdir "$tmp"' EXIT
if [ -n "${ZIG:-}" ]; then
  compile(){ "$ZIG" c++ -target wasm32-freestanding "$@"; }
  link(){ "$ZIG" wasm-ld "$@"; }
else
  compile(){ clang++ --target=wasm32-unknown-unknown "$@"; }
  link(){ wasm-ld "$@"; }
fi
compile -std=c++17 -Oz -nostdlib -fno-exceptions -fno-rtti -fno-builtin -c Core/preview.cpp -o "$tmp/preview.o"
link --no-entry --allow-undefined --export=block --export=clear --export=render --export=params --export-memory "$tmp/preview.o" -o "$tmp/preview.wasm"
python3 - "$tmp/preview.wasm" <<'PY'
import base64,pathlib,sys
f=pathlib.Path(sys.argv[1])
pathlib.Path('Web/engine.js').write_text("const wasm64='"+base64.b64encode(f.read_bytes()).decode()+"';\n")
PY
