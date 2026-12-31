# NOCTIS 3.0.0 Stable

O NOCTIS reúne a barra, o dock, a busca de aplicativos e a central de controle em uma sessão Hyprland para Arch Linux.

## O que mudou

- A central de controle agrupa os controles de áudio, a captura de tela e a seleção de região. O menu de energia mostra apenas os perfis oferecidos pelo sistema.
- O Estúdio permite pré-visualizar cores e tamanhos, salvar três estilos e desfazer a última alteração.
- A barra se adapta à largura da tela. O dock agrupa janelas do mesmo aplicativo.
- Os gestos no cabeçalho são opcionais. Há modos de movimento reduzido e sem animações.
- A telemetria consulta a GPU e atualiza os gráficos quando o painel ou o widget de sistema precisa deles.
- O comando `noctis verify` reconhece a versão informada pelo Quickshell em ambos os canais de saída e explica falhas de comunicação.

## Instalação

Ambiente de referência com Arch Linux, Hyprland 0.57.x, Quickshell 0.3.2 e Qt 6. Use uma conta comum. Para uma instalação nova, baixe o pacote e o arquivo de verificação da release na mesma pasta.

```bash
sha256sum -c NOCTIS-3.0.0-Stable.tar.gz.sha256 &&
test ! -e "$HOME/NOCTIS" &&
tar -xzf NOCTIS-3.0.0-Stable.tar.gz -C "$HOME" &&
cd "$HOME/NOCTIS" &&
./install.sh --dry-run
```

Revise os arquivos que serão substituídos. Saia da sessão gráfica e execute `~/NOCTIS/install.sh --minimal` em um TTY. Entre no Hyprland e rode `noctis verify`. Use **Super + Espaço** para buscar aplicativos e **Super + A** para abrir a central.

Se já usa o NOCTIS, preserve o perfil e as alterações locais antes de atualizar. Consulte o [guia de instalação e migração](https://github.com/nocturn3829p/NOCTIS/blob/v3.0.0/docs/INSTALACAO.md).

## Compatibilidade

A versão da interface e a correção do verificador foram confirmadas em uma VM com Hyprland. A disponibilidade de brilho, Wi-Fi, Bluetooth e perfis de energia depende do hardware e dos serviços. Múltiplos monitores, bloqueio e suspensão em hardware físico ainda precisam de validação. Confira o bloqueio antes de usar a suspensão.
