# Estado da versão 0.1.0

Esta prévia percorre as 18 fases e contém funcionalidades parciais. Não representa uma validação de produção.

| Fase | Entregue | Evidência ou pendência |
| --- | --- | --- |
| 01 | Arquitetura modular, CLI e perfil | Documentada |
| 02 | Logo, dois temas, relógio, solar, destaque, Matugen, prévia | Paleta e horário testados. Rede solar pendente |
| 03 | Manifestos de pacotes e diretórios | Conferidos com banco sincronizado local. AUR remoto indisponível |
| 04 | Hyprland Lua, dois layouts, gestos, regras, atalhos, workspace especial | Verificador 0.57.2 aceitou. Sem sessão real |
| 05 | IPC, relógio, PipeWire, MPRIS, UPower, modelos e cache | IPC e D-Bus sem ensaio funcional |
| 06 | Barra flutuante superior/inferior, tray, foco, roda, monitores | Sem bordas laterais. Fullscreen e bandeja pendem de teste |
| 07 | Rede, Bluetooth, áudio, captura, gravação, perfis, luz noturna | Rádio Wi-Fi e Bluetooth compõem o modo avião. Sem modem celular. Integrações físicas pendentes |
| 08 | Oito tipos de widgets, posições, largura, lista, eventos, nota, relógios, clima e gráficos | Persistência testada. Um alarme simultâneo. Sem agenda remota, visualizador CAVA integrado, editor genérico de ações pessoais ou gráfico por sensor |
| 09 | Spotlight, histórico, comandos, unidades, dock, janelas, favoritos, lixeira | Cálculos testados. Busca de emoji parcial em português. Menu da dock limitado a fixar/desafixar. Sem miniaturas ao vivo no Alt + Tab |
| 10 | Servidor de notificações, ações, arquivo, DND, prioridade crítica e energia | Agrupamento por ordenação. Sem regras de prioridade personalizadas. Privacidade depende do bloqueio seguro do compositor |
| 11 | Modelos Hyprlock e Hypridle, dim, DPMS, suspensão opcional | Não testado com PAM, tampa, bloqueio ou suspensão. Não há garantia de sincronização no hardware |
| 12 | Seis artes, galeria, favoritos, pesquisa, temporizador, transição e fundo por saída | PNGs QHD e persistência verificados. Galeria não recursiva. Renderização Wayland pendente |
| 13 | 34 categorias, busca, perfil, validação, atalhos, rollback | Algumas categorias abrem controles compartilhados. Escala personalizada para uma saída, sem editor de arranjo, frequência e resolução. Importação por caminho fixo na UI |
| 14 | Kitty, Fish, Starship, Fastfetch, Neovim, Btop, Cava, Yazi, GTK e Qt | Sintaxe parcial. Sem VS Code. Sincronização instantânea depende do app. Inglês parcial e algumas mensagens permanecem em português |
| 15 | Perfil gamer derivado, classes, VRR opt-in, energia, leitura PCI | Perfil testado. Sem integração automática GameMode/MangoHud, sem garantia de restauração após queda. Contadores Intel dependem do sysfs |
| 16 | Bash, links registrados, backup, atualização, desinstalação | Transação testada em HOME isolado. Sem instalar pacotes, modificar serviços ou simular desligamento abrupto |
| 17 | Testes Python, verificação Lua/QML, execução Qt offscreen | 15 testes. Há avisos estáticos. Sem benchmark de desktop |
| 18 | Guias, licença, prévias e pacote | Sem captura da sessão real ou publicação externa |

## Ambiente observado

Arch Linux, Hyprland 0.57.2-6, Quickshell 0.3.2 fornecido pela variante illogical-impulse-quickshell-git, Hyprlock 0.9.8, Hypridle 0.1.8 e Matugen 4.2.0. Lenovo 83KH, i915 e NVIDIA RTX 4050 Mobile. Nenhum parâmetro especial de driver foi gravado. O dry-run detectou dotfiles existentes. Não houve instalação real.

## Como interpretar os testes

- `./tests/run.sh` verifica sintaxe de Bash, Fish, Lua, Python, TOML, JSON, SVG e QML. O verificador do Hyprland aceita a configuração com os parâmetros gerados. A série Python cobre cálculo restrito, perfil, temas, validação, horários, dados, imagens, rollback e instalação isolada. Uma chamada de recarga do compositor usa mock.
- O teste de interface usa o Quickshell e substitui as cinco superfícies PanelWindow por Window do Qt em uma cópia descartável. Percorre 11 telas. O processo não pode criar sockets Unix no ambiente disponível. D-Bus, Hyprland IPC, PipeWire e NetworkManager não funcionam nesse ensaio. Não há simulação de hardware nem confirmação de cada botão.
- O analisador estático registrou 33 avisos na execução final. São 21 membros não resolvidos, seis referências ao tipo BluetoothAdapter, cinco PanelWindow não instanciáveis no analisador e um aviso de singleton. Logs em .lab/lint e .lab/log após a suíte. O carregamento do Spotlight também emitiu ocasionalmente um aviso de caminho SVG truncado. A origem exata não foi isolada.
- O teste gráfico não mediu RAM, CPU, latência ou FPS de uma sessão Wayland. Os valores exibidos pela telemetria são do host. Não são benchmarks da shell.

## Validação ainda necessária

Em máquina de teste, verificar início e saída sem instâncias duplicadas, segunda tela e desconexão, escala e rollback, todos os atalhos, troca de teclado, estados de bateria, emparelhamento, Wi-Fi protegido, PipeWire, notificações e bloqueio. Testar suspensão somente após validar o desbloqueio com uma sessão recuperável. Medir uso em repouso e em jogo, verificando também o runtime_status da GPU dedicada. Rever tamanhos de fonte grandes e telas estreitas.

## Referências de implementação

Foram usados os exemplos e stubs instalados em /usr/share/hypr, a ajuda das ferramentas e os metadados QML de /usr/lib/qt6/qml/Quickshell, junto das referências oficiais de [Lua e dispatchers do Hyprland 0.57](https://wiki.hypr.land/0.57.0/configuring/core/dispatchers/), [Hypridle](https://wiki.hypr.land/hypr-ecosystem/user/hypridle/), [Hyprlock](https://wiki.hypr.land/hypr-ecosystem/user/hyprlock/), [PanelWindow](https://quickshell.org/docs/v0.3.2/types/Quickshell/PanelWindow/), [NotificationServer](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Notifications/NotificationServer/), [Kitty](https://sw.kovidgoyal.net/kitty/conf/) e [Open-Meteo](https://open-meteo.com/en/docs). Nem todas as integrações tiveram documentação online acessível.
