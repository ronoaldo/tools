# ronoaldo/tools

Coleção pessoal de scripts, utilitários de linha de comando e arquivos de configuração usados no cotidiano de desenvolvimento, administração Linux e Google Cloud.

## Instalação

Clone o repositório no diretório de sua preferência (por exemplo `~/tools` ou `~/workspace/tools`) e use o `path-manager` para registrar o diretório `bin/` no seu `$PATH`:

```bash
git clone https://github.com/ronoaldo/tools ~/workspace/tools
~/workspace/tools/bin/path-manager --configure
~/workspace/tools/bin/path-manager --add "$HOME/workspace/tools/bin"
source ~/.bashrc
```

### Integrações opcionais no shell

* **Perfis isolados do `gcloud` (CLI + ADC + `quota_project`):**
  ```bash
  gcloud-config --configure
  source ~/.bashrc
  ```
* **Setup global de agentes (`~/.agents` -> `etc/agents`):**
  ```bash
  agents-setup              # cria symlink ~/.agents com backup seguro se já existir
  agents-setup --harnesses  # também vincula Gemini, OpenCode e Claude
  ```
* **Prompt com conta/projeto ativo do `gcloud` (compatível com `CLOUDSDK_CONFIG`):**
  ```bash
  echo 'source "$HOME/workspace/tools/etc/gcloud-ps1"' >> ~/.bashrc
  ```

## Estrutura do repositório

* `bin/` — Scripts e utilitários executáveis (sem sufixo de extensão) adicionados ao `$PATH`.
* `etc/` — Arquivos de configuração e dotfiles (`agents/`, `gcloud-ps1`, `vimrc`, `editorconfig`, `aws-cli-alias`, `xresources/`).
* `tests/` — Suítes de testes automatizados executadas em diretórios temporários isolados.
* `docs/` — Documentação de referência das ferramentas (ver [docs/README.md](./docs/README.md)).
* `third_party/` — Submódulos externos (`xclipsync`).

## Visão geral das ferramentas (`bin/`)

Execute `<ferramenta> --help` para ver o uso detalhado de cada comando.

### Cloud & GCP
* `gcloud-config` — Gerencia perfis isolados de configuração, ADC e `quota_project` do `gcloud` (`init`, `create`, `activate`, `use`, `exec`, `login`, `set-project`, `list`).
* `bqbkp` — Backup de datasets do BigQuery para diretório local ou bucket GCS.
* `launch-gc-vm` — Inicia/conecta em VMs do Compute Engine.
* `cloudbuid-emulator` — Execução local de passos do Cloud Build via Docker.
* `s3-repository` — Gerenciamento de repositório Debian hospedado em S3.

### Agentes, Shell & Sistema
* `agents-setup` — Configura de forma segura `~/.agents` (e harnesses opcionais) via symlink para `etc/agents/`.
* `bubble-agent` — Executa agentes de IA (`claude`, `agy`, `gemini`, etc.) em sandbox `bubblewrap` com host somente-leitura.
* `path-manager` — Gerenciador simples e deduplicado de entradas do `$PATH` via `~/.path`.
* `flatpak-gen-shims` — Gera shims no `$PATH` para aplicativos Flatpak.
* `controller-mapper` — Mapeia botões especiais de controles via `evdev` (ex.: DualSense).
* `dpkg-purge-all` — Lista e remove arquivos de configuração residuais de pacotes removidos no Debian/Ubuntu.
* `kernelbuild` — Automação de compilação de kernel Linux em pacotes `.deb`.
* `wpa-connect` — Utilitário CLI para conexão Wi-Fi via `wpa_supplicant`.

### Desenvolvimento & Git
* `git-clean-merged-branches` — Remove branches locais já mescladas ou com upstream removido.
* `replicate` — Executa o mesmo comando em vários subdiretórios/alvos.
* `jardiff` — Compara diferenças entre arquivos `.jar`/`.zip`.
* `grep-my-tar` — Busca palavras-chave dentro de arquivos `.tar`/`.tar.gz`.
* `binarr` — Converte arquivos binários em arrays de bytes.
* `base64url` — Codificador/decodificador Base64 URL-safe em Go (stdlib) via `stdin`/`stdout`.
* `zipit` — Compacta um diretório recursivamente em `.zip` usando Go (stdlib).
* `csv2html` — Converte CSV simples em tabela HTML.
* `random-key` — Gera chaves aleatórias a partir de `/dev/urandom`.
* `colorscheme` — Exibe a paleta de cores do terminal.

### Rede, Segurança & Mídia
* `check-ssl` / `show-cert` — Inspeciona e valida certificados TLS/SSL de um host.
* `dns-dump` — Consulta registros DNS comuns de um domínio.
* `connection-troubleshooter` — Diagnóstico rápido de IP externo, DNS e conectividade.
* `livestream` — Automação de transmissões (Twitch/YouTube).

## Testes e validação

```bash
make check   # lint (bash -n, shellcheck, go vet/gofmt) + suíte de testes
make docs    # regenera docs/README.md com docs/gen
```
