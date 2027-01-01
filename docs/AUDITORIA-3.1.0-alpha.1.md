# NOCTIS 3.1.0-alpha.1 — revisão técnica

**Escopo:** revisão estática do snapshot da branch `audit/3.1.0-alpha.1-review`, derivada de `main` em 2027-01-01.  
**Status:** auditoria inicial; não é certificação de estabilidade nem substitui ensaio em sessão Wayland real.

## Resumo

O repositório contém uma arquitetura coerente de shell Quickshell/QML, configuração Hyprland em Lua e CLI/backend Rust. O README reconhece corretamente que a sessão completa ainda não foi validada em Arch Linux real. A auditoria não deve promover esta versão a estável.

## Constatações

### 1. Documentação histórica não representa a implementação atual

- `docs/AUDITORIA.md` ainda descreve a linha 0.2.1 e componentes Python antigos.
- `docs/PROGRESSO.md` ainda apresenta o estado da versão 0.1.0 e lista o backend Python.
- O README e `Cargo.toml` identificam 3.1.0-alpha.1 e o backend Rust.

**Impacto:** quem consulta os documentos internos pode concluir incorretamente que a arquitetura atual usa Python ou que os resultados antigos validam o backend Rust. Os documentos antigos devem ser preservados como histórico, mas claramente marcados como não aplicáveis à versão 3.1.

### 2. Validação de sessão real permanece bloqueadora

A própria documentação registra que os testes de UI usam Quickshell offscreen com substituição de superfícies `PanelWindow` por `Window`, sem socket Wayland, IPC real do Hyprland, PipeWire, D-Bus ou NetworkManager funcionais.

**Impacto:** esses testes verificam partes da lógica e renderização, mas não validam inicialização real, ciclo de vida da sessão, integrações de hardware, bloqueio/desbloqueio, suspensão, múltiplos monitores ou recuperação de falhas.

### 3. Dependência de ambiente e compatibilidade

- O instalador exige Arch Linux x86_64 e Hyprland da série 0.57.x.
- O pacote depende de Quickshell, Qt 6, ferramentas Wayland e serviços do sistema.
- A lista base contém componentes opcionais de hardware e serviços; a presença de um pacote não garante que o recurso esteja disponível no equipamento.
- O executável versionado em `.local/bin/noctis` é um artefato compilado para Linux x86_64. O fluxo de desenvolvimento deve recompilá-lo com `scripts/build.sh` após alterações Rust.

**Impacto:** compatibilidade fora da matriz declarada não deve ser prometida. A instalação mínima precisa continuar sendo testada em uma VM limpa, sem configurações residuais de outras dotfiles.

### 4. Pontos de atenção no backend

- A busca de arquivos iniciada por `#` percorre recursivamente diretórios visíveis da HOME. Embora ignore nomes ocultos e `node_modules`, não impõe limite de profundidade, tempo ou quantidade de diretórios visitados. Em HOME grande, isso pode causar latência e consumo desnecessário.
- `available()` verifica se o caminho encontrado é um arquivo, mas não verifica explicitamente permissão de execução. Falhas de execução ainda são reportadas pelo lançamento do processo, porém a detecção de disponibilidade pode produzir falso positivo.
- A inicialização usa uma unidade transitória systemd por usuário. O próprio relatório histórico informa que sessões gráficas simultâneas na mesma conta não são suportadas; isso precisa estar explícito na documentação operacional.

Esses pontos foram registrados como riscos para investigação; não foram alterados sem teste de regressão que demonstre o comportamento pretendido.

## Verificações necessárias antes de uma versão estável

1. Rodar `cargo test --locked` e `cargo clippy --locked --all-targets -- -D warnings` com Rust 1.85+.
2. Rodar `./tests/run.sh` em Arch limpo e guardar logs completos.
3. Testar instalação mínima e completa em usuário descartável, incluindo backup, atualização, rollback e desinstalação.
4. Validar login/logout e reinício do serviço em sessão Hyprland real, com logs do journal.
5. Testar áudio, microfone, brilho, Wi-Fi, Bluetooth, notificações, captura, gravação e perfis de energia em hardware compatível.
6. Testar bloqueio e desbloqueio antes de qualquer teste de suspensão/hibernação.
7. Testar escalas fracionárias, fontes grandes, monitores múltiplos, hotplug e GPUs Intel/AMD/NVIDIA.
8. Medir RSS, CPU em repouso e atividade, tempo de inicialização e impacto em jogo; comparar no mesmo hardware e perfil.
9. Fazer a revisão de segurança do instalador, links, permissões, dados pessoais, comandos externos e caminhos customizados.

## Limites desta revisão

Esta revisão foi feita lendo os arquivos do GitHub. Não foi possível executar Cargo, qmllint, ShellCheck, o instalador ou a sessão gráfica dentro do ambiente conectado ao GitHub. Nenhuma alteração funcional do backend foi feita sem possibilidade de compilar e executar testes. A branch de auditoria foi criada sem modificar `main`.

## Conclusão

A 3.1.0-alpha.1 é uma candidata experimental com uma base Rust/QML real, mas ainda não há evidência suficiente para chamá-la de estável. O próximo passo de maior valor é executar a matriz de testes em uma VM Arch limpa e corrigir os problemas reproduzíveis, mantendo a sessão real como critério de aceite.
