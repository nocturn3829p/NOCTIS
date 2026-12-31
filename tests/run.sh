#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(realpath "$0")")/.."
cargo test --locked
./scripts/build.sh
mkdir -p .lab/{home,run}
chmod 700 .lab/run
source tests/env
unset NOCTIS_EXTERNAL_NOTIFICATIONS
mkdir -p "$HOME"/{.config,.local/bin}
ln -sfn "$PWD/.config/hypr" "$HOME/.config/hypr"
ln -sfn "$PWD/.local/bin/noctis" "$HOME/.local/bin/noctis"
for f in *.sh scripts/*.sh tests/*.sh tests/env; do bash -n "$f"; done
for f in .config/hypr/{,modules/}*.lua .config/nvim/*.lua; do luac -p "$f"; done
fish -n .config/fish/config.fish
python - <<'PY'
import tomllib,json,pathlib,xml.etree.ElementTree as ET
from pathlib import Path
for f in [*Path("scripts").glob("*.py"),*Path("tests").glob("*.py")]:
    compile(f.read_text(),str(f),"exec")
for f in Path(".config").rglob("*.toml"):tomllib.loads(f.read_text())
for f in Path(".config").rglob("*.json*"):json.loads(f.read_text())
ET.parse("assets/logo/noctis.svg")
PY
./install.sh --dry-run >.lab/plan
python3 tests/test.py
python tests/regression.py
python3 tests/migration.py
if command -v node >/dev/null; then node tests/shell-metrics.cjs; fi
noctis generate
Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua" >.lab/hypr 2>&1
grep 'config ok' .lab/hypr
mapfile -t files < <(find .config/quickshell -name '*.qml')
/usr/lib/qt6/bin/qmlformat "${files[@]}" >/dev/null
/usr/lib/qt6/bin/qmllint -I /usr/lib/qt6/qml "${files[@]}" >.lab/lint 2>&1 || {
    if grep -i '^error:' .lab/lint || ! grep -q '^Warning:' .lab/lint; then exit 1; fi
}
echo "Avisos do qmllint em .lab/lint: $(grep -c '^Warning:' .lab/lint)"
noctis set dnd false
noctis theme dark
python tests/ui.py
