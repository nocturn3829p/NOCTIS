<p align="center"><img src="assets/logo/noctis.svg" width="72" alt="Lua crescente da NOCTIS"></p>
<h1 align="center">N O C T I S</h1>
<p align="center">Noctis Shell · Arch Linux · Hyprland 0.57 · Quickshell 0.3.2 · Qt 6</p>

**3.1.0-alpha.1 · Rust** · [Migração e reversão](docs/RUST.md) · [Instalação](docs/INSTALACAO.md) · [Atalhos](docs/ATALHOS.md)

Versão experimental do NOCTIS para Arch Linux x86_64. O executável Rust controla a sessão, a busca, as preferências, a telemetria e os links do instalador. A interface continua em QML e a configuração do Hyprland em Lua.

## Teste separado da versão estável

Extraia o pacote no diretório pessoal, mantendo a pasta NOCTIS original. O pacote inclui o código, o Cargo.lock e o executável para Linux x86_64. Para testar sem alterar os links de instalação, execute `~/NOCTIS-Rust/rust.sh testar`.

Para ativar ou reverter, consulte [o procedimento de migração](docs/RUST.md). A versão Rust ainda precisa de validação gráfica em uma sessão Hyprland real.

## Conferir a sessão

Após entrar novamente no Hyprland, rode `noctis verify` no terminal. O comando verifica o socket Wayland, o compositor, o serviço do usuário, a versão carregada pela interface em uma tela, o PipeWire e o serviço de notificações. Retorna zero quando todas as verificações passam. Wi-Fi, Bluetooth, brilho e o perfil de desempenho dependem do hardware disponível.

Confira também a busca com Super + Espaço, a central com Super + A, o tema, o volume, o modo silencioso e a captura. Teste uma nova entrada na sessão para verificar a persistência. A verificação automática não testa cliques, bloqueio ou suspensão.

## Telemetria

Com os painéis fechados, a barra consulta rede, brilho e modo silencioso. A central acrescenta perfis de energia, luz noturna e gravação. O painel e o widget de sistema fixado ativam os gráficos e sensores. Fixar a bateria mantém os perfis de energia disponíveis.

Compare os dados no terminal com `noctis metrics idle`, `noctis metrics control` e `noctis metrics full`. O comando sem argumento continua mostrando a leitura completa.

## Animações

Abra **Central de controle → Personalizar → Animações**. A seleção é salva na hora. Use **Testar animação** para visualizar o ritmo escolhido.

| Opção | Entrada dos painéis |
|---|---|
| Rápido | 140 ms |
| Suave | 240 ms |
| Reduzido | 90 ms de opacidade, sem deslocamento |
| Sem efeitos | Imediata |
| Personalizado | Preserva os controles anteriores de movimento e duração, de 120 a 300 ms |

O modo Gamer suspende os efeitos. O perfil reduzido também desativa as animações do compositor. Os painéis fecham imediatamente para liberar o teclado e a captura de tela.

Arraste a área do título com o botão esquerdo ou toque e arraste. Na central, arraste para a esquerda para abrir as notificações. Nas notificações, arraste para a direita para voltar. Arraste o título para baixo para fechar. Os gestos ignoram movimentos curtos e diagonais. Use **Gestos no cabeçalho** para desligá-los. O gesto nativo de três dedos para trocar de área de trabalho permanece independente.

No terminal, use `noctis effects preset reduced`, `noctis effects preset custom` ou `noctis effects gestures off`. As escolhas ficam em `~/.config/noctis/effects.json`, separado do perfil geral e dos estilos salvos.

## Como usar o Estúdio visual

Abra **Central de controle → Personalizar → Aparência**.

1. Em **Estilos**, escolha Compacto, Clássico ou Amplo. Selecione uma cor de destaque ou use a primeira opção para acompanhar o tema. As cores do estúdio afetam a interface do Quickshell.
2. Em **Medidas**, ajuste a altura da barra, os ícones do dock, os cantos e o espaço entre os controles.
3. Em **Salvos**, guarde a prévia em um dos três espaços. Para substituir um estilo, confirme no mesmo botão. O ícone de olho carrega a prévia.
4. **Aplicar** mantém a configuração. **Cancelar** descarta a prévia. A seta de retorno alterna entre o estilo aplicado e o anterior.

A troca de tema Midnight/Dawn no topo da tela é independente e imediata. Salvar um estilo não troca o tema, o papel de parede ou a configuração de renderização. Para preservar também os estilos em uma cópia de segurança, inclua `~/.config/noctis/appearance.json`. A exportação do perfil geral não inclui esse arquivo.

## Barra e dock

A barra ajusta o número de áreas visíveis à largura do monitor. Use a roda sobre os indicadores para navegar. Em uma tela estreita, a data e depois o relógio cedem espaço aos controles. O logotipo continua abrindo o painel.

O dock destaca a janela ativa com um traço e marca os outros aplicativos abertos com um ponto. Clique para alternar entre as janelas do mesmo aplicativo. Use a roda para percorrer uma lista longa, arraste um favorito para reordená-lo ou use o botão direito para fixar ou soltar. Em Aparência, ajuste a barra e os ícones. Em Dock, controle a ampliação e a ocultação automática.

## Central de controle

- Wi-Fi e Bluetooth mostram o nome da conexão ou a disponibilidade do dispositivo. Um ponto indica os atalhos ativos.
- **Capturar** salva a tela inteira. **Avançado → Selecionar região** abre o seletor.
- **Personalizar** abre Aparência. Papéis de parede e notificações ficam em **Avançado**.
- Clique no perfil de energia para escolher um dos modos oferecidos pelo sistema. Os perfis e os controles avançados se alternam.
- Os ícones de volume e microfone alternam o mudo. O brilho requer um dispositivo de iluminação compatível.

## Tamanhos iniciais

Em **Configurações → Aparência**, selecione Compacto, Clássico ou Amplo. Ajuste os controles para ver as mudanças na área de trabalho. Aplicar salva os dois tamanhos juntos. Cancelar ou sair desse painel descarta a prévia.

| Estilo | Altura da barra | Ícones do dock |
| --- | ---: | ---: |
| Compacto | 34 px | 24 px |
| Clássico | 36 px | 32 px |
| Amplo | 44 px | 40 px |

A opção Clássico preserva as dimensões da 0.2.2. O comando `noctis appearance 36 32` também as restaura. Os tamanhos ficam em `~/.config/noctis/appearance.json`, fora do perfil exportado. O tema e o modo de renderização da VM permanecem intactos.

As imagens abaixo e o [relatório da 0.2.2](docs/VALIDACAO-0.2.2.md) documentam versões anteriores.

| Midnight | Dawn |
| --- | --- |
| ![Galeria escura](docs/previas/midnight.png) | ![Galeria clara](docs/previas/dawn.png) |

Capturas do componente QML em Qt Quick offscreen. O teste troca as superfícies de camada por janelas Qt. [Central de controle 0.2.1](docs/previas/controle.png) · [Settings](docs/previas/ajustes.png)

## Comece pela simulação

Execute no diretório extraído, como usuário comum.

```bash
./install.sh --dry-run
```

A simulação lista dependências e destinos. A instalação é uma operação separada, cria links para este diretório e pode substituir arquivos após confirmação. Não mova o checkout instalado. Para preservar uma sessão em andamento, instale de um TTY após sair do ambiente gráfico. Não use sudo no script inteiro.

[Instalação](docs/INSTALACAO.md) · [Personalização](docs/PERSONALIZACAO.md) · [Atalhos](docs/ATALHOS.md) · [Diagnóstico e recuperação](docs/RECUPERACAO.md) · [Arquitetura](docs/ARQUITETURA.md) · [Auditoria, testes e pendências da 0.2.1](docs/AUDITORIA.md)

## Uso

- **Super + Espaço** encontra aplicativos. Digite `= 12 km em mi`, `@ título` ou `# arquivo`. O prefixo `>` executa Bash apenas após selecionar o resultado.
- **Super + A** abre a central de controle. **Super + D** reúne agenda, tarefas, relógio e telemetria.
- **Super + I** personaliza o ambiente. **Super + H** edita os atalhos. Os campos são salvos com Enter.
- **Super + T** alterna o tema. **Super + W** escolhe um dos seis fundos originais. **Super + G** aplica o perfil gamer.

```bash
noctis help
noctis doctor
noctis status
noctis theme light
noctis gamemode toggle
noctis backup
```

## Desenvolvimento

O diretório `.config/quickshell/noctis` contém a shell. O executável `.local/bin/noctis` é compilado a partir de `src/` por `./scripts/build.sh`. A entrada do compositor é `.config/hypr/hyprland.lua`. Os arquivos de bloqueio nesse diretório são modelos, renderizados para o perfil pessoal. As listas de pacotes ficam em `packages/`.

```bash
./tests/run.sh
```

A suíte usa `.lab/` como HOME descartável e mantém logs locais. Requer as ferramentas Qt 6, Python, Fish, Lua, Hyprland, Matugen e Quickshell instaladas. Para gerar de novo os fundos, instale python-pillow e execute `python scripts/art.py`. Os PNGs prontos já estão incluídos.

O aplicativo consulta a [Open-Meteo](https://open-meteo.com/) somente ao ativar clima ou horário solar. As coordenadas são enviadas ao serviço. O histórico persistente e a captura de clipes iniciam desligados.

Licença MIT para o código e a arte original. Fontes, temas de ícones, aplicativos e serviços externos mantêm suas próprias licenças.

## Inicialização da sessão

A entrada Lua solicita uma unidade transitória do systemd do usuário no início do Hyprland. A instalação deve permanecer no mesmo caminho. Entre novamente na sessão depois de atualizar de 0.1.0. Evite adicionar outro autostart ao UWSM ou ao compositor.

```bash
~/.local/bin/noctis status
systemctl --user status noctis-shell.service
journalctl --user -b -u noctis-shell.service
```

Se a inicialização gráfica falhar na VM, use `~/.local/bin/noctis set software true` e `~/.local/bin/noctis restart` em um terminal da sessão. Para voltar à seleção automática do Qt, use `false` e reinicie a shell. A versão anterior do verificador foi testada em uma VM com Hyprland. Confira os dispositivos e o bloqueio na sua máquina. As prévias da galeria e dos ajustes são da versão anterior.
