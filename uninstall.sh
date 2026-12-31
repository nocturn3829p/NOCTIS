#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$(realpath "$0")")"
(( EUID != 0 )) || exit 1
read -rp 'Remover links registrados e restaurar backups? [s/N] ' answer
[[ $answer == [Ss] ]] || exit 0
if [[ -e $HOME/.local/state/noctis/links.json ]]; then
    if [[ -e ${XDG_RUNTIME_DIR:-/nonexistent}/noctis/game ]]; then .local/bin/noctis gamemode off; fi
    .local/bin/noctis stop || true
    systemctl --user stop noctis-{idle,night,agent,clip,inhibit}.service || true
fi
.local/bin/noctis links remove
