# NOCTIS 0.2.1 · auditoria de 31/12/2026

**Candidata experimental.** A análise usou os arquivos do workspace. O diretório Git não trazia histórico acessível. Não houve sincronização com o remoto, instalação no perfil real, publicação ou release.

## Diagnóstico

- Na central antiga o modelo do Repeater incluía N.stats.record, N.p e propriedades de rádio. Um teste QtTest pressionou Midnight, substituiu a amostra de telemetria e soltou o mouse. O objeto de destino mudou, down ficou falso e o tema continuou escuro. Sem a atualização, o clique funcionou. A grade agora tem instâncias estáveis com vínculos individuais. O teste repete a sequência e exige a troca de tema observada após o retorno do estado gravado pela CLI. A reprodução explica cliques perdidos durante a atualização. A inatividade contínua relatada na VM ainda requer diagnóstico na sessão original.
- A área de fechamento fica atrás da folha e seus controles. A sobreposição das notificações foi restringida durante a interação. Erros da CLI antes dependiam de IPC, e chamadas externas descartavam stderr. Process acompanha as ações curtas, registra falhas e apresenta a mensagem. O teste injeta tamanho inválido e confere a mensagem. Aplicativos de longa duração continuam desacoplados.
- Dock.qml original, linha 13, consultava monitorFor(screen) dentro de visible. A decisão dependia da própria superfície que o compositor poderia recriar. A variante por tela agora resolve o workspace a partir de modelData, compartilhado com a barra. A alteração elimina essa dependência circular potencial. O aviso original precisa ser conferido no compositor.
- O login já usava hyprland.start e qs -n -d. O teste local não identificou por que o login da VM falhou. A nova entrada inicia uma única unidade transitória de usuário, transmite o ambiente da sessão e registra erros. O UWSM pode gerenciar a sessão sem uma segunda entrada de autostart. A unidade é compartilhada por usuário, portanto sessões gráficas simultâneas da mesma conta não são suportadas. A saída usa o evento shutdown e PartOf=graphical-session.target. O processo verifica o socket antes de iniciar a shell novamente.
- A central mede 368 px em espaço suficiente e limita a altura a 85% da altura lógica descontada a barra de 36 px. A grade mantém duas colunas de conectividade e três de ações. A barra e o dock compartilham o estado do workspace. Brilho, áudio, energia e rádios ausentes têm indicação de indisponibilidade. O temporizador de agenda deixa de executar a CLI a cada minuto sem evento, alarme ou tema programado.

## Evidências locais

Arch, Hyprland 0.57.2-6, Qt 6.12.1-2 e Quickshell 0.3.2 fornecido por illogical-impulse-quickshell-git. A variante instalada no laboratório impede concluir equivalência com o pacote oficial. A lista do projeto pede quickshell. O banco local do pacman resolveu os 45 nomes da base e 12 extras via pacman -Si. Faltaram localmente papirus-icon-theme, inter-font, qt6ct, blueman, pacman-contrib, firefox, thunar, neovim e yazi.

| Ensaio | Resultado e alcance |
| --- | --- |
| Bash, Fish, Lua, Python, TOML, JSON, SVG, qmlformat | Validações da suíte concluídas. ShellCheck ausente |
| Hyprland --verify-config | config ok. Socket IPC indisponível |
| Python | 19 testes concluídos, incluindo perfil, rollback, temas, links, reinstalação, update e restauração. Rádios, energia e início supervisionado usam mocks |
| Instalação | Dry-run real. Minimal e full em HOME temporário com pacman simulado e sudo bloqueado. Sem instalação de pacotes ou habilitação de serviços |
| qmllint | 32 avisos, sendo 23 propriedades, cinco tipos não instanciáveis, três tipos não resolvidos e um de importação. Consulte .lab/lint |
| Quickshell offscreen | 11 telas em cópia que troca PanelWindow por Window. Clique de tema com atualização durante a pressão, retorno a Midnight, DND ligado e desligado, expansão, ajustes, energia, reiniciar e cancelar, erro de validação. O teste de energia intercepta o comando final |
| Geometria | Dez resoluções entre 1024×768 e 3840×2160, incluindo 3440×1440, divididas por 1, 1,25, 1,5, 1,75 e 2. As 50 verificações medem limites externos da central expandida. Não exercitam o protocolo de escala fracionária nem todos os layouts internos |
| Shell original offscreen | Falha esperada em Desktop.qml com No PanelWindow backend loaded. Não houve sessão Wayland acessível. IPC, PipeWire, D-Bus e NetworkManager indisponíveis no ensaio. Houve aviso intermitente de caminho SVG truncado no Spotlight em execução anterior |

### Amostra de desempenho

Uma execução por variante, Qt offscreen software, janela 1440×900, central aberta 200 ms após a carga do perfil. Medição até a mensagem Configuration Loaded e leitura de /proc do processo qs 1,5 s depois. As duas cópias QML usaram o mesmo perfil e backend Python atualizado. A medição compara a UI anterior com uma versão intermediária da candidata. Não mede login, FPS ou repouso Wayland.

| UI | Até Configuration Loaded | RSS | CPU acumulada | Processos na amostra |
| --- | ---: | ---: | ---: | ---: |
| 0.1.0 | 128 ms | 194372 KiB | 0,31 s | 1 qs e 0 filhos diretos |
| 0.2.1 em desenvolvimento | 143 ms | 194796 KiB | 0,31 s | 1 qs e 0 filhos diretos |

A amostra não demonstra ganho de desempenho. Repita em sessão real, com perfil equivalente, usando systemctl --user show noctis-shell.service -p MainPID -p MemoryCurrent -p CPUUsageNSec e a árvore de processos do serviço.

## Roteiro de aceite pendente

Use conta descartável e VM recuperável. Para cada ação, registre o pressionamento e a liberação, o resultado no journal, a leitura independente antes e depois e o retorno visual. Repita com o serviço ausente e confira a mensagem. Restaure as preferências ao final. Rode ./tests/run.sh antes do ensaio. Os logs ficam em .lab/log, .lab/clicks.log, .lab/hypr e .lab/lint.

1. Em Arch limpo, rode o dry-run e instale o modo mínimo. Faça login sem terminal. Confira noctis status, qs list e journalctl --user -b -u noctis-shell. Repita noctis start e confira um único PID. Saia e verifique a unidade por TTY. Repita em full e com UWSM. Teste recuperação após falha em sessão descartável.
2. Abra Super+A e compare Wi-Fi com nmcli radio wifi e nmcli device status. Conecte a uma rede autorizada. Confira Bluetooth com bluetoothctl show e devices Connected. Desligue e religue o modo avião e confira a restauração. Repita sem adaptadores.
3. Arraste volume e microfone e alterne os mutes. Compare com wpctl get-volume @DEFAULT_AUDIO_SINK@ e @DEFAULT_AUDIO_SOURCE@. Compare brilho com brightnessctl -c backlight get e max. Confira perfis com powerprofilesctl get e luz noturna com systemctl --user status noctis-night.
4. Alterne Midnight, Dawn, Gamer e DND. Confira state.json, hyprctl configerrors e notify-send com urgência normal e crítica. Verifique histórico, ações e descarte. Repita com outro dono de org.freedesktop.Notifications. Silêncio e Não perturbe representam o mesmo modo interno. O mute de áudio é separado.
5. Capture uma região e confira PNG e clipboard. Grave e pare um vídeo. Troque wallpaper por monitor, personalize e reinicie a shell. Lance e focalize aplicativos pelo Spotlight e pelo dock, fixe, reordene, solte e teste tela cheia. Confira hyprctl clients e hyprctl workspaces. Não há gerenciador de instalação de aplicativos integrado.
6. Repita a matriz de tests/ui.py com escalas reais, incluindo fontes maiores, barra inferior, rolagem até o último controle, segunda tela e desconexão a quente. Confira o journal quanto a binding loops. Compare hardware e software em Virtio, Intel, AMD e NVIDIA. A divergência Qt 6.12.0/6.12.1 da VM não foi reproduzida.
7. Em VM com snapshot e acesso de recuperação, teste bloqueio e desbloqueio antes da suspensão. Verifique cancelamento e confirmação de suspensão, hibernação quando disponível, logout, reinício e desligamento em ciclos separados. Não execute essas ações sobre uma sessão com trabalho aberto.
8. Valide upgrade real desde a versão antiga e desinstalação fora da sessão. Compare os arquivos originais e o perfil arquivado. Verifique conflitos de serviços e permissões em hardware real.

## Arquivos alterados e criados

- Raiz — README.md, CHANGELOG.md, install.sh, update.sh.
- Configuração — .config/hypr/hyprland.lua, .config/noctis/defaults.json e themes.json.
- .config/quickshell/noctis — shell.qml, services/N.qml, components/{Card,Level,QuickAction,Tile}.qml e modules/{Bar,ConnectionsPanel,Control,Dock,Inbox,Power,Settings,Toast}.qml.
- Backend — .local/bin/noctis, lib/session.py e lib/telemetry.py.
- Empacotamento — packages/core, packages/extra e scripts/package.sh.
- Validação — tests/run.sh, tests/test.py e tests/ui.py.
- Guias — docs/AUDITORIA.md, docs/INSTALACAO.md, docs/PERSONALIZACAO.md, docs/RECUPERACAO.md e docs/previas/controle.png.
