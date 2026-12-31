# Arquitetura
1. Hyprland 0.57 lê Lua estático e parâmetros gerados localmente. A inicialização seleciona o caminho exato da shell.
2. Quickshell cria superfícies por saída e carrega painéis sob demanda. IPC local separa atalhos e UI dos serviços.
3. A CLI valida o perfil JSON, serializa gravações com flock e produz arquivos derivados para os aplicativos. Dados pessoais ficam fora do checkout na instalação.
4. O instalador registra links e guarda os originais. Testes usam HOME e barramento de sessão independentes.
