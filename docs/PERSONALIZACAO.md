# Personalização

## Dados e caminhos

- `~/.config/noctis/profile.json` guarda preferências. As chaves e valores iniciais estão em `.config/noctis/defaults.json`. Use JSON real para booleanos, arrays e números.
- `notes.json` guarda notas, tarefas, datas e temporizadores. `recent.json` registra aplicativos recentes. `history.json` contém no máximo cem notificações se ativado. Os dados são locais e não criptografados. O Cliphist administra o próprio banco.
- `state.json`, `session.lua`, `colors.lua`, `gtk.css` e os arquivos de bloqueio gerados são derivados. Não edite esses arquivos. O caminho opcional `~/.config/noctis/custom.lua` é carregado por último. Coloque nele apenas código confiável.
- `noctis backup` grava `export.json`. `noctis restore` lê o mesmo arquivo e mantém os ajustes locais de aplicativos, autostart, monitores, inatividade, agenda de temas e privacidade mais sensíveis. Aceitam caminho como argumento. Não exportam notas, arquivos do usuário ou todos os caches. O perfil anterior é salvo em `before.json`.

## Exemplos

```bash
noctis set accent '"#9F88EA"'
noctis set opacity 0.93
noctis set blur 3
noctis set motion false
noctis set keyboard '"br"'
noctis set schedule '"clock"'
noctis set day 7
noctis set night 19
noctis set dynamic true
noctis set directory '"~/Pictures"'
noctis set interval 30
noctis set games '["classe-exata-do-jogo"]'
noctis theme export "$HOME/midnight.json"
noctis theme import "$HOME/midnight.json"
```

A passagem do ponteiro pelos botões de tema mostra uma prévia dentro da shell. Clique para aplicar. A cor manual prevalece sobre o Matugen. Use `noctis set accent '""'` para removê-la. Uma paleta importada é aplicada ao tema atual e contém as doze chaves de `themes.json`. Aplicativos externos podem precisar ser reabertos. Qt depende de qt6ct e alguns aplicativos GTK ignoram CSS externo.

A opção solar usa `schedule` igual a `sun`, latitude e longitude. Recife foi adotado como ponto inicial configurável, sem geolocalização automática. A consulta é armazenada por cerca de 30 minutos. Sem dados solares do dia, usam-se day e night. O relógio segue o fuso local.

## Painel

Na categoria Widgets, use o nome para alternar visibilidade, a seta para subir, o alfinete para fixar e o retângulo para alternar a largura. Desative o bloqueio de posição antes de arrastar no desktop. Os widgets são replicados em cada monitor. A opção de fixação individual também aceita um widget principal. O modo gamer suspende a camada de widgets. Em Notas, confirme com Enter. O temporizador aceita minutos ou HH:mm. O alarme é conferido a cada minuto. Só um alarme fica ativo por vez.

Os aplicativos favoritos usam IDs de arquivos desktop sem a extensão. Listas nos campos gráficos usam vírgulas. A inicialização aceita nomes de executáveis sem argumentos. As classes de jogos podem ser consultadas com `hyprctl clients`. O modo gamer deriva os valores efetivos sem substituir o perfil e tenta restaurar o perfil de energia anterior. VRR é opt-in. Não há overclock ou seleção forçada de GPU.

## Terminal

Fish usa suas sugestões e histórico nativos. Os atalhos `ll`, `gs` e `nd` listam arquivos, resumem o Git e executam o diagnóstico. Starship usa as cores ANSI do Kitty. Neovim atualiza os destaques ao ganhar foco. A foto do bloqueio vem de `~/.face` quando presente. Caso contrário, é usada a lua da NOCTIS.

## Escala

Escolha uma saída em Monitores, confirme e então altere a escala. Cada alteração requer confirmação em até 15 segundos. O processo local restaura os valores anteriores se não houver confirmação. A regra gerada trata uma saída personalizada por perfil, as demais usam escala automática. A recuperação não foi testada com telas físicas.

## Central e dock na 0.2.1

O botão Midnight ou Dawn alterna o tema e volta ao agendamento manual. Silêncio controla Não perturbe do servidor interno. O ícone do alto-falante controla o mute do PipeWire. O modo Gamer força silêncio e desativa movimento e dock até sair. Avançado agrupa redes, pareamento, mixer, saídas, modo avião, inibição e gravação.

```bash
noctis set autoHideDock false
noctis set zoom false
noctis set motion false
noctis set software true
noctis restart
```

Use o botão direito em um aplicativo do dock para fixar ou soltar. A estrela do Spotlight também altera favoritos. A opção de software precisa de reinício. As demais opções acima são lidas do perfil. As cores padrão ficam em `.config/noctis/themes.json`. As medidas comuns ficam em `services/N.qml` na pasta do Quickshell.
