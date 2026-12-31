#!/usr/bin/env bash
set -euo pipefail
umask 077
cd -- "$(dirname -- "$(realpath "$0")")"
export PYTHONDONTWRITEBYTECODE=1
(( EUID != 0 )) || { echo "Use uma conta comum."; exit 1; }
ask() { local answer; read -rp "$1 [s/N] " answer; [[ $answer == [Ss] ]]; }
mode=${1:---interactive}
case $mode in --dry-run|--minimal|--full|--interactive) ;; *) echo "Opção inválida"; exit 2;; esac
[[ -f /etc/arch-release ]] || { echo "Requer Arch Linux."; exit 1; }
printf '\n☾   N O C T I S    /    %s\n' "$mode"
cat /sys/class/dmi/id/{sys_vendor,product_name} 2>/dev/null || true
lspci -k 2>/dev/null | grep -A3 -Ei 'VGA|3D controller|Display controller' || true
for f in /sys/class/drm/card*-*/modes; do
    if [[ -s $f ]]; then printf '%s ' "$f"; head -1 "$f"; fi
done
hyprctl monitors 2>/dev/null | grep -E 'Monitor|[0-9]x[0-9]' || true
pacman -Q hyprland || true
for d in ~/.config/{hypr,quickshell,caelestia,noctalia,illogical-impulse,end-4,quickshell/{ii,caelestia,noctalia},waybar,mako,dunst,swaync}; do
    if [[ -e $d ]]; then echo "Revisar conflito: $d"; fi
done
pacman -Qq 2>/dev/null | grep -Ei 'illogical-impulse|caelestia|noctalia|end-4' |head -10 || true
mapfile -t core < packages/core
mapfile -t extra < packages/extra
selected=()
if [[ $mode == --interactive ]]; then
    if ask "Incluir todos os aplicativos opcionais e temas GTK/Qt?"; then mode=--full
    else
        for pkg in "${extra[@]}" fastfetch appearance; do if ask "Incluir $pkg?"; then selected+=("$pkg"); fi; done
    fi
fi
if [[ $mode == --full || $mode == --dry-run ]]; then selected=("${extra[@]}" fastfetch appearance); fi
missing=()
for pkg in "${core[@]}" "${selected[@]}"; do
    [[ $pkg == appearance || " ${missing[*]} " == *" $pkg "* ]] && continue
    if ! pacman -T "$pkg" &>/dev/null; then missing+=("$pkg"); fi
done
echo "Faltando: ${missing[*]:-nenhum}"
if [[ ! -x .local/bin/noctis ]]; then ./scripts/build.sh; fi
for script in .local/bin/noctis update.sh uninstall.sh; do
    [[ -x $script ]] || { echo "Sem permissão de execução: $script" >&2; exit 1; }
done
.local/bin/noctis links plan dark "${selected[@]}"
[[ $mode == --dry-run ]] && exit 0
read -rp 'Tema inicial [dark/light] ' theme
theme=${theme:-dark}
[[ $theme == dark || $theme == light ]] || exit 2
ask "Criar backups e substituir os destinos acima por links para $PWD?" || exit 0
mkdir -p "$HOME/.local/state/noctis"
exec > >(tee -a "$HOME/.local/state/noctis/install.log") 2>&1
if (( ${#missing[@]} )); then
    ask "Atualizar o sistema e instalar dependências oficiais com pacman -Syu?" || exit 1
    sudo pacman -Syu --needed -- "${missing[@]}"
fi
[[ $(pacman -Q hyprland) == "hyprland 0.57."* ]] || { echo "Versão fora da série 0.57"; exit 1; }
if [[ ! -d /usr/share/icons/Bibata-Modern-Classic ]]; then
    for helper in paru yay; do
        if command -v "$helper" >/dev/null && "$helper" -Si bibata-cursor-theme-bin >/dev/null 2>&1; then
            if ask "Revisar e instalar Bibata pelo $helper (AUR)?"; then "$helper" -S --needed bibata-cursor-theme-bin; fi
            break
        fi
    done
fi
if ask "Habilitar NetworkManager e Bluetooth na inicialização?"; then sudo systemctl enable NetworkManager.service bluetooth.service; fi
.local/bin/noctis links install "$theme" "${selected[@]}"
echo 'Concluído. Use uma nova sessão Hyprland. Mantenha a pasta do projeto neste local.'
