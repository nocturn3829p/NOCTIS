# Diagnóstico e recuperação

## Antes de entrar

Use uma conta de teste e deixe um TTY acessível. Não confie no bloqueio, na suspensão ou nos atalhos de emergência até verificar o fluxo na sua máquina. O instalador não modifica a autenticação.

## Tela preta ou erro Lua

Entre em um TTY, por exemplo Ctrl + Alt + F3. Faça login na mesma conta e entre na pasta original do projeto. Com a instalação presente, confira o perfil e a configuração.

```bash
~/.local/bin/noctis doctor
Hyprland --verify-config -c "$HOME/.config/hypr/hyprland.lua"
```

Se o problema surgiu em um arquivo pessoal, preserve uma cópia de `~/.config/noctis/` e confira `custom.lua`, `profile.json` e `before.json`. O comando `noctis generate` recompila o perfil. Para voltar à configuração anterior à instalação, saia da sessão gráfica e execute `./uninstall.sh`. Não use sudo.

## Arquivos divergentes

Os registros ficam em `~/.local/state/noctis/links.json`. O instalador guarda originais em `backups/<data>/` com o caminho relativo ao HOME. O removedor compara cada link com o destino registrado. Arquivos modificados que substituíram um link são preservados. Confira os itens divergentes antes de copiar manualmente um original. Se a instalação foi interrompida abruptamente, confira também o journal.json do último diretório. Não apague o checkout enquanto houver links apontando para ele.

## Shell e serviços

```bash
noctis status
noctis restart
qs list
systemctl --user status noctis-idle.service pipewire.service wireplumber.service
journalctl --user -b -u noctis-idle.service
hyprctl configerrors
```

Se o IPC estiver indisponível, confira WAYLAND_DISPLAY, XDG_RUNTIME_DIR e HYPRLAND_INSTANCE_SIGNATURE no terminal da própria sessão. O serviço de notificações é omitido se houver outro dono do nome D-Bus. Identifique o dono via `busctl --user status org.freedesktop.Notifications`. Oculte ou desative somente o serviço conflitante que você decidir substituir. O mesmo vale para outros processos Hypridle.

Se controles avançados não abrirem, verifique os pacotes blueman e pavucontrol. Se o brilho estiver ausente, confira `brightnessctl --list`. Em equipamento híbrido, verifique o driver com `lspci -k`. A ausência de leitura não indica utilização zero. O driver pode não expor o contador.

## Privacidade e energia

O histórico de notificações local é limpo ao desligar a opção. Desligar o observador de clipes não apaga o histórico independente do Cliphist. Use `noctis gamemode off` antes de encerrar uma sessão gamer. Se ela terminar abruptamente e o perfil de energia persistir, confira `powerprofilesctl get` e selecione o perfil desejado na central.

## Falha no início da sessão 0.2.1

```bash
cat ~/.local/state/noctis/session.log
systemctl --user status noctis-shell.service
journalctl --user -b -u noctis-shell.service -u noctis-night.service
pacman -Q qt6-base qt6-declarative quickshell
quickshell -V
hyprctl monitors
```

O primeiro log cobre a entrada Lua e a CLI. A saída da shell fica no journal. A unidade permite três partidas em 60 segundos com dois segundos entre tentativas após falha. Após resolver a causa, use `noctis restart`. Se o gerenciador ainda indicar limite, aguarde a janela de 60 segundos. Sem gerenciador systemd de usuário ou socket Wayland válido, o início supervisionado não funciona.

Avisos de Mesa, EGL e DRI2 isolados não distinguem falha do driver, ausência de aceleração 3D ou erro posterior no QML. Compare os logs com `noctis set software true` seguido de `noctis restart`. Volte com `noctis set software false` e reinicie a shell. A instalação nova em QEMU/KVM usa software por padrão. Reinstalar preserva a escolha do perfil existente. Confira aceleração 3D do Virtio no host e os drivers no convidado. Para divergências de Qt, confira o provedor com `pacman -Qo /usr/bin/quickshell`. Faça atualizações completas no Arch e reconstrua variantes locais contra o Qt instalado quando necessário. Não fixe uma versão isolada do Qt.

Se o painel abrir sem resposta, compare `noctis status`, os horários de modificação de `~/.config/noctis/state.json` e o journal. Confira `test -x ~/.local/bin/noctis`. Uma chamada de terminal a `noctis theme toggle` deve alterar o estado e atualizar a interface. Repita para desfazer. Com servidor de notificações externo, reinicie a shell após resolver o conflito.
