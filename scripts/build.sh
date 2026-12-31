#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(realpath "$0")")/.."
command -v cargo >/dev/null || { echo 'Instale Rust e Cargo para compilar.' >&2; exit 1; }
cargo build --locked --release --target-dir target
mkdir -p .local/bin
tmp=$(mktemp .local/bin/.noctis-XXXXXXXX)
trap 'rm -f "$tmp"' EXIT
install -m755 target/release/noctis "$tmp"
[[ $("$tmp" version) == "NOCTIS $(cat VERSION)" ]]
mv -fT "$tmp" .local/bin/noctis
