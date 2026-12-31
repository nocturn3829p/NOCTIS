# Instalação

Para trocar a 3.0.0 instalada pela alpha Rust sem mover o projeto original, consulte [Migração](RUST.md). As instruções abaixo cobrem instalações novas. Ao usar apenas o código-fonte, execute `./scripts/build.sh` com Rust, Cargo e um linker C instalados.

Use Arch Linux com pacotes atualizados de forma consistente. A configuração foi escrita para Hyprland 0.57.x em Lua e Quickshell 0.3.2. Outras versões não foram validadas. O instalador usa os caminhos convencionais de HOME. Não suporta raízes XDG personalizadas nem diretórios-pai redirecionados por links.

1. Extraia o projeto em uma pasta permanente. Entre nela e rode `./install.sh --dry-run`. Confira principalmente os itens BACKUP. Verifique as listas `packages/core` e `packages/extra`.
2. Se outra shell estiver instalada, confira seus mecanismos de autostart e serviços de usuário. A NOCTIS não remove outros projetos. Duas barras ou dois agentes de autenticação podem competir.
3. Saia da sessão gráfica. Escolha um modo abaixo e confira a confirmação. Para testar sem arriscar seu perfil diário, prefira uma conta de teste.
4. Entre numa sessão Hyprland. Use `noctis doctor` e confira o bloqueio antes de confiar na suspensão. Use a tecla Super com Enter para abrir o terminal.

| Comando | Operação |
| --- | --- |
| `./install.sh` | Seleção interativa de opcionais |
| `./install.sh --minimal` | Base, Kitty e shell |
| `./install.sh --full` | Inclui os aplicativos extras e links GTK/Qt |
| `./update.sh` | Fast-forward se houver origin Git e validação dos links atuais |
| `./uninstall.sh` | Restaura os originais e arquiva o perfil |

A seleção `appearance` inclui GTK 3, GTK 4 e qt6ct. O pacote Bibata é opcional e depende da consulta ao AUR pelo yay ou paru já instalado. Revise o PKGBUILD. O script usa `pacman -T` para respeitar provedores instalados, inclusive variantes do Quickshell. Não realiza atualização parcial do banco com pacman -Sy. Se houver conflito entre gerenciadores de rede ou perfis de energia, cancele a instalação de pacotes e resolva o conflito primeiro.

O evento Lua hyprland.start executa noctis session. Ele cria noctis-shell.service com systemd-run --user e acompanha quickshell -n -p em primeiro plano dentro da unidade. A CLI usa o mesmo caminho. Os processos auxiliares usam unidades transitórias de usuário com prefixo noctis-. O instalador oferece habilitar NetworkManager e Bluetooth no boot. O shell de login, PAM, drivers e kernel ficam intactos. Fish é opcional e pode ser iniciado com `fish`.

O log da etapa de instalação fica em `~/.local/state/noctis/install.log`. O diário e os backups de arquivos ficam no mesmo diretório. A reversão automática cobre a transação dos arquivos. Pacotes e serviços globais habilitados com autorização não são revertidos. O atualizador não reverte commits nem instala novas dependências automaticamente.

Na 0.2.1, Blueman, Pavucontrol, Fastfetch e pacman-contrib entram na base para atender ações presentes na interface. O arquivo de aparência do Fastfetch permanece opcional. Se faltarem pacotes, a confirmação inclui uma atualização completa com `pacman -Syu`. Revise a transação do pacman. Habilitar NetworkManager e Bluetooth para o boot não inicia esses serviços na sessão atual. Confira o estado após reiniciar.

Para migrar, guarde uma cópia de `~/.config/noctis` e mantenha o caminho do checkout. Verifique o dry-run e execute `./install.sh --minimal` para resolver novas dependências. A reinstalação preserva o perfil e os links já registrados. Depois, saia e entre novamente para carregar o novo autostart. Não habilite a unidade transitória com systemctl enable.
