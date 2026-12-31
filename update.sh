#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$(realpath "$0")")"
(( EUID != 0 )) || exit 1
if [[ -d .git ]] && git remote get-url origin &>/dev/null; then
    git diff --quiet && git diff --cached --quiet || { echo "Há alterações locais"; exit 1; }
    git pull --ff-only
fi
mapfile -t core < packages/core
if ! pacman -T "${core[@]}"; then
    echo "Dependências ausentes. Execute ./install.sh --minimal para revisar a instalação." >&2
    exit 1
fi
./scripts/build.sh
.local/bin/noctis links update
if [[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]]; then
    hyprctl reload
    .local/bin/noctis reload
fi
