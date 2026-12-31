# NOCTIS 0.2.2 · Validação antes da 3.0

A candidata corrige os caminhos observados na 0.2.1. A validação do código foi feita em Linux sem sessão gráfica. A versão continua experimental.

## Resultado local

- 15 testes da suíte original passaram. Quatro dependem do Arch, de matugen ou de Hyprland com qmlformat e ficaram pendentes.
- 13 testes de regressão passaram em diretórios temporários. Os testes de captura usam comandos simulados, inclusive uma seleção de 2,3 segundos. A saída de imagem é uma amostra para testar o transporte dos bytes.
- A regressão cobre cancelamento, falha de seleção, falha de cópia, histórico vazio e corrompido, preservação do perfil, Dunst, energia, modo Gamer, persistência da opção de software e ausência do socket Wayland.
- A causa da criação inicial do arquivo vazio não foi reproduzida. A leitura agora recupera esse caso. Uma falha no perfil principal continua visível para evitar perda de preferências.

## Atualização

Na VM com a 0.2.1 instalada em ~/NOCTIS, use o atualizador avulso com --vm. Esse modo persiste a opção de software somente no perfil da NOCTIS. Encerre a sessão e entre de novo para iniciar a shell com QApplication. No computador principal, omita --vm. Não publique o diretório de backups. O atualizador não executa Git.

Em uma instalação nova, mantenha o projeto extraído no caminho definitivo e execute ./install.sh --full como usuário comum no Arch. O instalador solicita a escolha do tema. Em QEMU/KVM, a preferência inicial é por software e pode ser desativada nos ajustes. Se o modo Gamer estiver ativo, Silêncio permanece bloqueado até sair desse modo.

## Critérios para iniciar a 3.0

1. Rodar bash tests/run.sh em ambiente Arch de teste. Verificar as telas offscreen, geometria, interações e os avisos do Qt.
2. Em uma sessão Wayland nova, confirmar um único serviço noctis-shell, resposta de noctis status e abertura da central sem terminal. O aviso de versão do Qt requer validação do pacote do sistema.
3. Testar seleção lenta, Esc, tela inteira e conteúdo do clipboard. Conferir Silêncio com Dunst e com o servidor interno separadamente. Conferir retorno do Gamer sem forçar Performance.
4. Validar múltiplos monitores, áudio, rádios, brilho e bloqueio em hardware compatível. A VM não oferece todos esses dispositivos. Testar energia em ambiente descartável.
5. Validar a atualização, a restauração e a instalação limpa. Arquivar os resultados antes de promover a versão.

## Retorno do teste na VM Arch Linux

O usuário confirmou a inicialização automática sem terminal e o funcionamento do botão Capturar após o ajuste integrado neste pacote. Também confirmou o controle do modo silencioso e a exibição de apenas dois perfis de energia na VM. A seleção de região pelo menu avançado e os dispositivos físicos precisam de validação separada.
