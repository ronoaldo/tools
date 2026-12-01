# AGENTS.md — Guia para Agentes em `ronoaldo/tools`

Este repositório reúne scripts autocontidos, configurações de shell e pequenos utilitários Linux clonados em múltiplas máquinas e expostos no `$PATH` via `bin/path-manager`.

## Estrutura do repositório

* `bin/` — Executáveis sem extensão (`.sh`, `.py` etc. não são usados no nome). Cada arquivo deve ser autocontido e possuir permissão `+x`.
* `etc/` — Dotfiles e scripts de shell feitos para `source` (ex.: `etc/gcloud-ps1`, `etc/vimrc`, `etc/editorconfig`).
* `tests/` — Testes automatizados (`*_test.sh`). Devem rodar isolados em `$TMPDIR` com mocks, **nunca** lendo ou modificando `$HOME`, `~/.bashrc` ou `~/.config/gcloud` reais do usuário.
* `docs/` — Documentação gerada/auxiliar.
* `third_party/` — Submódulos externos.

## Convenções de implementação

1. **Zero dependências externas por padrão:** priorize Bash + coreutils/awk/sed ou standard library (Go / Python 3 stdlib). Evite adicionar ferramentas ou pacotes de terceiros desnecessários.
2. **Scripts Bash em `bin/`:**
   * Use `set -euo pipefail` em todo script novo ou significativamente editado.
   * Implemente `-h` e `--help` saindo com código `0` e **sem efeitos colaterais**.
   * Envie logs, avisos e erros para `stderr`; mantenha `stdout` limpo para composição em pipes.
   * Nomes em `kebab-case`, sem extensão de arquivo.
   * Valide entradas que viram caminhos de arquivo (evite path traversal e expansões sem aspas).
3. **Scripts feitos para `source` em `etc/`:**
   * Use sempre `local` em funções para não vazar ou sobrescrever variáveis de ambiente da sessão do usuário (ex.: `CLOUDSDK_CONFIG`).
   * Trate variáveis opcionais de forma segura sob `set -u` (ex.: `${PS1:-}`).
4. **Ferramentas que alteram o ambiente do shell atual:**
   * Um executável em `bin/` não altera variáveis do shell pai diretamente. Siga o padrão já adotado em `bin/path-manager` e `bin/gcloud-config`: exponha `shell-init`/`env` + `--configure` (idempotente, com marcador único no `~/.bashrc`).
5. **Escopo cirúrgico:**
   * Existem scripts legados em `bin/` (ex.: `cloudbuid-emulator` com typo histórico no nome). Não remova nem refatore scripts fora do escopo pedido.

## Cuidados importantes

* **Geração de documentação (`docs/gen`):** use `make docs` (ou `./docs/gen`). Ao contrário do antigo `docs/gen.sh`, `docs/gen` só executa `--help` em ferramentas que declaram suporte seguro (`# supports: --help` ou lista segura) e extrai estaticamente a ajuda dos scripts legados.
* **Arquivos em `bin/` entram diretamente no `$PATH`:** nunca coloque arquivos de teste, helpers não executáveis ou artefatos temporários dentro de `bin/`.

## Verificação obrigatória antes de concluir alterações

1. Execute as validações completas do repositório:
   ```bash
   make check
   ```
   *(Valida sintaxe `bash -n`, `shellcheck`, `gofmt`/`go vet` em ferramentas Go, bit `+x`, shebangs e executa `tests/*_test.sh`.)*
2. Para uma ferramenta específica:
   ```bash
   bash -n bin/<ferramenta>
   ./tests/<ferramenta>_test.sh
   ```
3. Verifique `--help` do script alterado e `git status` / `git diff` antes de encerrar.

## Git e commits

* **Nunca** faça `git commit` ou `git push` sem solicitação explícita do usuário.
* Quando solicitado a commitar:
  * Siga Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `bin:`) coerente com o `git log`.
  * Passe a mensagem completa em uma única string `-m` (sem múltiplas flags `-m`).
  * Inclua `Co-Authored-By: <Ferramenta> (with <Modelo>)` no rodapé da mensagem.
