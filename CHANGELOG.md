# Histórico

## 3.1.0-alpha.1

- Migração da CLI, dos serviços de sessão, da geração de perfil e da transação de links para Rust.
- Teste isolado, ativação e retorno à 3.0.0 com `rust.sh`.
- Mantidos o contrato JSON usado pelo QML e os atalhos da 3.0.0.
- O clima opcional usa curl. A coleta de espaço disponível usa df. Python permanece nas ferramentas de desenvolvimento.

## 3.0.0 Stable

- [Instalação e destaques da versão](docs/RELEASE-3.0.0.md).
- Corrigido o falso negativo do verificador de interface. A consulta aceita a versão em stdout ou stderr e relata o erro quando o cliente falha.

- Verificação da sessão com `noctis verify` e confirmação da versão carregada pelo Quickshell.
- A tela de ajustes usa a versão do estado gerado pelo NOCTIS.
- Uma leitura inválida da capacidade de hibernação desativa a opção até a próxima detecção.
- O diagnóstico ignora a ausência de adaptador Bluetooth na VM.

## 3.0.0-beta.1

- Consultas de hardware conforme os painéis visíveis. O perfil ativo é lido da lista quando indicado.
- Recuperação do histórico de CPU e das amostras temporárias inválidas.
- A interface mantém o último estado quando a nova leitura está incompleta.
- A geração evita arquivos temporários quando o conteúdo continua igual.

## 3.0.0-alpha.5

- Entrada lateral ou vertical dos painéis e transição das notificações.
- Gestos opcionais no cabeçalho da central e das notificações. Arrastar para baixo fecha os painéis.
- Cinco perfis de movimento, demonstração na interface e prioridade do modo Gamer.

## 3.0.0-alpha.4

- Estúdio visual com prévia, três espaços pessoais, cores adaptadas aos temas e retorno ao estilo anterior.
- Tamanhos antigos continuam compatíveis. A linha de comando preserva os estilos salvos ao redimensionar a barra e o dock.

## 3.0.0-alpha.3

- Barra com grupos separados, janela ativa em telas largas, áreas de trabalho adaptáveis e relógio central.
- Dock com separadores, indicadores de atividade, rolagem e agrupamento por identificador sem distinguir maiúsculas ou o sufixo .desktop.
- Testes de geometria e comportamento com Node.js em tests/shell-metrics.cjs. Node é opcional para os testes.

## 3.0.0-alpha.2

- Central compacta com conexões em cartões horizontais, grade adaptativa, indicadores de seleção e controles de áudio agrupados.
- Os painéis de energia e opções avançadas agora se alternam. Personalizar abre Aparência.
- Mantém a captura direta, os perfis disponíveis, o suporte ao Dunst e as dimensões da Alpha 1.

## 3.0.0-alpha.1

- Prévia na área de trabalho, três estilos de tamanho e controles separados para a barra e o dock.
- Salvamento conjunto e validação de limites. A reordenação do dock acompanha a largura de cada item.
- A base mantém a captura direta da revisão 0.2.2 e o suporte ao Dunst.

## 0.2.2 · Experimental · 31/12/2026

- O botão Capturar executa diretamente noctis capture. A seleção de região fica em Avançado.
- A seleção com slurp passa a aguardar o usuário. O painel fecha antes da captura e o salvamento independe da cópia.
- O histórico de aplicativos recentes vazio ou inválido deixa de bloquear temas e controles. Dados inválidos não vazios ficam em recent.invalid-*.
- Silêncio usa dunstctl quando disponível. O modo Gamer preserva o estado de pausa do Dunst e respeita os perfis de energia oferecidos.
- Dock com valores booleanos explícitos, menus Qt com QApplication e leitura protegida da telemetria.
- Novas instalações em QEMU/KVM preferem software na shell. Perfis existentes mantêm a escolha. O comando noctis --version consulta VERSION.
- Consulte [Validação](docs/VALIDACAO-0.2.2.md) antes de promover esta candidata.

## 0.2.1 · Candidata experimental · 31/12/2026

- Preserva o botão pressionado durante atualizações da telemetria. Ações curtas da CLI passam a devolver erros diretamente ao QML.
- Central de 368 px com rolagem, perfil de energia expansível, controles de áudio e indicação de indisponibilidade. Ajustes na paleta Midnight, barra e dock.
- Separa a consulta do workspace da visibilidade das superfícies. Adiciona ocultação configurável ao dock.
- Integra o login Lua a uma unidade transitória com limite de reinícios. A opção de software vale somente para o processo da shell.
- Revê dependências do modo mínimo, atualização de pacotes, testes de interação e instalação. Consulte [a auditoria](docs/AUDITORIA.md) antes de migrar.

## 0.1.0 · 30/12/2026

Primeira prévia de Noctis Shell para Hyprland 0.57. Inclui as paletas Midnight e Dawn, seis fundos originais, Spotlight, dashboard, barra, dock, central de controle, notificações e ajustes. Introduz a CLI, o instalador com diário de links e a suíte isolada. Limites conhecidos em docs/PROGRESSO.md.
