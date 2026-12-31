# NOCTIS 3.1.0-alpha.1

## Instalação já registrada da 3.0.0

Use a mesma conta que instalou a 3.0.0. O pacote para Linux x86_64 inclui um executável glibc compilado em modo release e o código-fonte. Não é preciso instalar o compilador para usar esse executável. Mantenha as duas pastas. O teste usa cópias temporárias das preferências e descarta seus resultados.

```bash
cd ~/Downloads
sha256sum -c NOCTIS-Rust-3.1.0-alpha.1-qt6-x86_64.tar.gz.sha256 &&
test ! -e "$HOME/NOCTIS-Rust" &&
tar -xzf NOCTIS-Rust-3.1.0-alpha.1-qt6-x86_64.tar.gz -C "$HOME" &&
"$HOME/NOCTIS-Rust/rust.sh" testar
```

A ativação exige o arquivo de registro em ~/.local/state/noctis/links.json. Ela verifica se os links ainda apontam para a 3.0.0 e interrompe a operação se detectar divergências. O perfil permanece em ~/.config/noctis. As preferências são compartilhadas entre as duas versões.

1. Salve o trabalho e encerre a sessão do Hyprland. Use um TTY e entre com sua conta comum.
2. Execute `~/NOCTIS-Rust/rust.sh ativar`. Mantenha a pasta ativa no mesmo lugar. Guarde o caminho do backup impresso pelo instalador.
3. Entre novamente no Hyprland. Confira `noctis version` e `noctis verify`. Teste Super + Espaço, Super + A, captura, som, tema, modo silencioso e modo Gamer.
4. Para voltar à 3.0.0, encerre a sessão, execute `~/NOCTIS-Rust/rust.sh voltar` no TTY e entre novamente. A reversão troca os links e gera novamente o estado com a CLI anterior. Ela mantém as preferências atuais. Os backups de perfil ficam em ~/.local/state/noctis/backups.

Se uma verificação do Hyprland ou do QML falhar durante a troca, o instalador tenta restaurar os links e o perfil. Não remova os diretórios de backup nem o registro rust-previous.json enquanto estiver testando. Evite mudar o conjunto de links instalados antes de voltar.

## Compilar e desenvolver

Use Rust e Cargo 1.85 ou mais recentes, um linker C e acesso às dependências do Cargo na primeira compilação.

```bash
./scripts/build.sh
cargo test --locked
mkdir -p .lab
python3 tests/test.py
python3 tests/regression.py
python3 tests/migration.py
node tests/shell-metrics.cjs
```

O binário precisa ficar em .local/bin/noctis dentro da pasta do projeto para localizar os arquivos QML, Lua e JSON. O script de compilação verifica a versão antes de trocar o binário. Python continua sendo usado em testes, na conferência do pacote e na geração opcional de arte. Os scripts de entrada do instalador usam Bash. A consulta de clima é opcional e usa curl com Open-Meteo. As licenças das dependências usadas no binário estão em LICENCAS-RUST.txt.

## Limites da validação

Compilado com Rust 1.85.1 em Linux x86_64. A comparação com 3.0.0 cobriu 20 estados sucessivos e sete arquivos derivados, com caminhos e versões normalizados. As transações de links foram exercitadas com verificação gráfica simulada. A execução real do novo backend no Arch com Hyprland, Quickshell, D-Bus e hardware continua pendente. A confirmação na VM da versão 3.0.0 se aplica apenas ao backend anterior.
