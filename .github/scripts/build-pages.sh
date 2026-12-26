#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
output_dir="$(realpath -m -- "${1:?Usage: build-pages.sh NEW_OUTPUT_DIRECTORY}")"
godot="${GODOT:-godot}"

mkdir -- "$output_dir"
cp pages/{index.html,catalog.css,market-drift.webp,crossing-dash.webp} "$output_dir/"
mkdir -- "$output_dir/crossing-dash" "$output_dir/market-drift"
cp games/crossing-dash/{index.html,style.css,game.js} "$output_dir/crossing-dash/"
"$godot" --headless --path games/market-drift/src --export-release Web "$output_dir/market-drift/index.html"
for extension in html js pck wasm; do
  test -s "$output_dir/market-drift/index.$extension"
done
