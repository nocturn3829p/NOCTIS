#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
cli="$PWD/.local/bin/noctis"
if [[ ! -x $cli ]]; then ./scripts/build.sh; fi
case ${1:-testar} in
  testar)
    tmp=$(mktemp -d)
    trap 'rm -rf -- "$tmp"' EXIT
    mkdir -p "$tmp/.config/noctis"
    for f in profile.json appearance.json effects.json; do
        if [[ -f $HOME/.config/noctis/$f ]]; then
            cp -- "$HOME/.config/noctis/$f" "$tmp/.config/noctis/"
        fi
    done
    export HOME=$tmp XDG_RUNTIME_DIR=$tmp XDG_CONFIG_HOME="$tmp/.config"
    unset WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE DISPLAY DBUS_SESSION_BUS_ADDRESS
    "$cli" version
    "$cli" generate
    "$cli" theme toggle
    "$cli" effects preset reduced
    "$cli" appearance 36 32
    [[ $("$cli" search = "1,5 km em m") == 1500 ]]
    [[ -s $tmp/.config/noctis/session.lua && -s $tmp/.config/noctis/state.json ]]
    echo 'Teste isolado concluído. Sua instalação não foi alterada.'
    ;;
  ativar|voltar)
    if [[ $1 == ativar ]]; then op=migrate; else op=revert; fi
    "$cli" links "$op"
    echo 'Concluído. Entre novamente no Hyprland e rode noctis verify.'
    ;;
  *) echo 'Use ./rust.sh testar, ativar ou voltar' >&2; exit 2;;
esac
