## ``agents-setup``

Uses `#!/bin/bash` as interpreter

```
agents-setup - Configura symlinks seguros para etc/agents em ~/.agents

Uso:
  agents-setup [install] [--harnesses] [--dry-run]
  agents-setup status
  agents-setup [-h|--help]

Comandos:
  install       Cria o symlink ~/.agents -> <repo>/etc/agents (padrão).
                Se ~/.agents já existir e não for o symlink esperado,
                faz backup com timestamp antes de substituir.
  status        Exibe o estado atual de ~/.agents e dos harnesses conhecidos.

Opções:
  --harnesses   Também configura symlinks dos harnesses globais apontando
                para ~/.agents/AGENTS.md:
                  - ~/.gemini/GEMINI.md
                  - ~/.config/opencode/AGENTS.md
                  - ~/.claude/CLAUDE.md
  -n, --dry-run Simula as alterações sem modificar arquivos ou diretórios.
  -h, --help    Exibe esta ajuda e sai com código 0.
```

## ``base64url``

Uses `#!/bin/sh` (Go stdlib via `go run`) as interpreter

```
base64url - URL-safe Base64 encoder/decoder

Usage:
    base64url [-d|--decode] [-h|--help]

Options:
    -d, --decode  Decode instead of encode (reads stdin, writes stdout).
    -h, --help    Show this help message and exit.
```

## ``binarr``

Uses `#!/bin/bash` as interpreter

```
binarr - binary file to byte array

Simple utility to dump binary files as byte arrays

Usage:
	binarr [OPTIONS] binary_file

Where OPTIONS can be:
	-h|--help	displays this message and exits.
```

## ``bqbkp``

Uses `#!/bin/bash` as interpreter

```
Usage bqbkp DATASET [gs://BUCKET/[PREFIX] | PREFIX]

DATASET will be backed up either in a local folder if PREFIX
doesn't start with gs://, otherwise, it will be backed up to
the provided bucket and prefix path.
```

## ``bubble-agent``

Uses `#!/bin/bash` as interpreter

```

bubble-agent - executa agentes de IA dentro de um sandbox bubblewrap.

O host inteiro e montado somente-leitura (para o agente enxergar todas as
ferramentas ja instaladas sem poder danifica-las) e apenas o diretorio
corrente, mais os diretorios de estado do proprio agente, ficam com escrita.

Os perfis abaixo declaram apenas o ESTADO de cada agente (caminhos que ele
mesmo define). O local de INSTALACAO nunca e fixado: e descoberto a partir do
executavel resolvido no PATH, seguindo symlinks, shebangs e os caminhos
citados por wrappers em shell.

Uso:
  bubble-agent <agente> [args...]

Opcionalmente, um link simbolico chamado bubble-<agente> dispensa o primeiro
argumento: "ln -s bubble-agent ~/bin/bubble-claude" faz "bubble-claude ..."
equivaler a "bubble-agent claude ...".

Variaveis de ambiente:
  BUBBLE_RW       caminhos extras com escrita, separados por ':'
  BUBBLE_RO       caminhos extras somente-leitura, separados por ':'
  BUBBLE_BIN      executavel do agente, quando nao estiver no PATH
  BUBBLE_HOME_RO  se definido, monta todo o $HOME somente-leitura, expondo
  BUBBLE_DEBUG    se definido, imprime a linha de comando do bwrap
  BUBBLE_DRYRUN   se definido, imprime a linha de comando e sai sem executar
```

## ``check-ssl``

Uses `#!/bin/bash` as interpreter

```
Usage:  check-ssl HOST

Will check and validate the provided HOST SSL certificates.
Use the environment variable SSL_PORT to change the connection port
from 443 to something else.
```

## ``cloudbuid-emulator``

Uses `#!/bin/bash` as interpreter

```
cloudbuid-emulator: parse and execute cloudbuild.yaml steps.

Usage: cloudbuid-emulator [-h|--help] [YAML_FILE]

Where:
	YAML_FILE is an optional alternative to ./cloudbuild.yaml

	-h|--help will print this help and exit.
```

## ``colorscheme``

Uses `#!/bin/bash` as interpreter

```
Usage: colorscheme

Prints the foreground/background colors in your terminal.
```

## ``connection-troubleshooter``

Uses `#!/bin/bash` as interpreter

```
connection-troubleshooter - Quick external IP, DNS, and HTTP connectivity check

Usage:
	connection-troubleshooter [HOST]
	connection-troubleshooter [-h|--help]

Arguments:
	HOST    Target hostname to resolve and probe (default: www.google.com.br)

Options:
	-h, --help    Show this help message and exit.
```

## ``controller-mapper``

Uses `#!/usr/bin/env python3` as interpreter

```
usage: controller-mapper [-h]

Mapeia botões especiais de controles (Xbox/DualSense) para F12 via evdev.

options:
  -h, --help  show this help message and exit
```

## ``csv2html``

Uses `#!/bin/bash` as interpreter

```
csv2html: converts CSV files into HTML tables.

Tested on simple files, without quoting. May produce
funky results in those cases.

Usage:
    -h|--help   displays this help and exit.
```

## ``dns-dump``

Uses `#!/bin/bash` as interpreter

```
Use dns-dump NAKED_DOMAIN

This will print out a set of common DNS records for the given
naked domain and the following sub-domains: www. mx.
```

## ``dpkg-purge-all``

Uses `#!/bin/bash` as interpreter

```
dpkg-purge-all - shortcut to remove unused configuration
files from Debian systems.

*** USE AT YOUR OWN RISK ***

Usage: dpkg-purge-all [-l|--list|--remove]

	-l
	--list
		list removed packages with configurations
		left on your system

	--remove
		remove all configuration files from
		removed packages.
```

## ``flatpak-gen-shims``

Uses `#!/usr/bin/env bash` as interpreter

```
[flatpak-gen-shims] No config file found. Creating ~/.config/flatpak-shim-config
Usage: flatpak-gen-shims [OPTIONS]

Options:
  --add <Application ID> <Custom Command>  Add or update a custom command mapping in the config file.
  --help, -h                             Display this help message and exit.

Examples:
  flatpak-gen-shims --add com.discordapp.Discord discord
    This adds or updates the mapping for the application ID 'com.discordapp.Discord' to use the custom command 'discord'.

  flatpak-gen-shims
    This will remove old shims, create new shims for all installed Flatpak apps, and use any custom commands defined in the config file.

The configuration file is located at ~/.config/flatpak-shim-config.
```

## ``gcloud-config``

Uses `#!/bin/bash` as interpreter

```
gcloud-config - Gerenciador de perfis isolados do gcloud (CLI + ADC)

Uso:
  gcloud-config <comando> [argumentos...]

Comandos:
  init [nome]
      Inicializa ~/.config/gcloud-profiles e migra o ~/.config/gcloud atual
      para o perfil informado (padrão: default), substituindo-o por um symlink.

  create <nome> [--project ID] [--region REGIAO] [--no-login]
      Cria um novo perfil isolado, executa "gcloud auth login --update-adc"
      (exceto com --no-login) e aplica projeto/região opcionais.

  activate <nome>
      Troca o perfil GLOBAL ativo atualizando atomicamente ~/.config/gcloud.
      Afeta novos terminais, IDEs, Antigravity e qualquer processo sem
      CLOUDSDK_CONFIG definido.

  use <nome | --global>
      Ativa o perfil SOMENTE no shell atual exportando CLOUDSDK_CONFIG
      (requer a função de shell instalada via "--configure" ou "shell-init").
      Use "--global" (ou sem argumentos) para voltar a seguir o perfil global.

  exec <nome> [--] <comando...>
      Executa um comando pontual com CLOUDSDK_CONFIG apontando para o perfil,
      sem alterar o perfil global nem o shell atual.

  login [nome] [args...]
      Executa "gcloud auth login --update-adc" para o perfil informado (ou
      para o perfil efetivo atual), renovando CLI e ADC em um único login.

  set-project <projeto> [--profile <nome>] [--no-quota]
      Atualiza o projeto da CLI ("gcloud config set project") e sincroniza o
      quota_project_id do ADC ("application-default set-quota-project") no
      perfil efetivo atual (ou no perfil indicado por --profile).

  list
      Lista todos os perfis, destacando o global ativo (*), o override do
      shell atual (>), conta, projeto e estado do ADC/quota_project.

  current [--short]
      Exibe o perfil efetivo atual e sua origem (shell ou global).

  env [nome | --global]
      Imprime os comandos shell (export/unset CLOUDSDK_CONFIG) para eval.

  delete <nome> [--force]
      Remove um perfil inativo (recusa remover o perfil global ou do shell).

  shell-init
      Imprime a função shell necessária para o subcomando "use".

  --configure
      Adiciona a inicialização da função shell ao ~/.bashrc.

  -h, --help
      Exibe esta ajuda.

Variáveis de ambiente:
  GCLOUD_PROFILES_DIR  Diretório dos perfis (padrão: ~/.config/gcloud-profiles)
  GCLOUD_CONFIG_LINK   Caminho do symlink global (padrão: ~/.config/gcloud)
```

## ``git-clean-merged-branches``

Uses `#!/bin/bash` as interpreter

```
git-clean-merged-branches - no inline usage text available (see bin/git-clean-merged-branches)
```

## ``grep-my-tar``

Uses `#!/bin/bash` as interpreter

```
Usage: grep-my-tar TARFILE KEYWORD

This script will help you find a keyword inside all
files in a .tar/.tar.gz archive. It will use the Awk
command to search for keyword and print the filename
when the keyword matches.
```

## ``jardiff``

Uses `#!/bin/bash` as interpreter

```
$PROGRAM $VERSION - Copyright (C) 2013 $AUTHOR
Displays diferences in two jar/zip files.

Use $PROGRAM jar1 jar2

Examples:
	jardiff commons-collections-3.2.jar commons-collections-3.2.1.jar
```

## ``kernelbuild``

Uses `#!/bin/bash` as interpreter

```
Usage kernelbuild [OPTIONS]

Where OPTIONS can be:
	--kernel-version|-k
		Configures the kernel version (default=latest)
	--fast
		Enable multiple jobs in parallel. 24 jobs
	--build-number|-b
		Enables a specific build number after 
		"~custom" on kernel package revision
	--safe-config
		Try to safely configure the kernel
	--optimal-config
		Try to make an optimized kernel configuration.
		You must have all modules loaded to help the configuration
		guess the right modules to include.
	--help
		Prints this help and ext
```

## ``launch-gc-vm``

Uses `#!/bin/bash` as interpreter

```
launch-gc-vm - Start a Compute Engine VM and wait for startup completion

Usage: launch-gc-vm [-h|--help] PROJECT_ID ZONE VM_NAME
```

## ``livestream``

Uses `#!/usr/bin/bash` as interpreter

```
livestream - no inline usage text available (see bin/livestream)
```

## ``path-manager``

Uses `#!/bin/bash` as interpreter

```
path-manager - Simple Path Manager for Unix

Usage: path-manager [-d|-a|-c]

Options:
	-d
	--display
	--print
		Displays currently user-friendly path, one
		entry per line
	-a path
	--add path
		Adds a new path to the path file ~/.path
	-c
	--configure
		Configures your ~/.bashrc file to read and
		add paths from ~/.path

To reload your PATH:
$ source $(which path-manager)
```

## ``random-key``

Uses `#!/bin/bash` as interpreter

```
Usage: random-key [KEY-SIZE]
```

## ``replicate``

Uses `#!/bin/bash` as interpreter

```
Usage: replicate [--no-fail-fast|--help|-h] COMMAND

Where:
	--no-fail-fast
		Avoids calling "set -e". May be dangerous
		depending of the command you are using
	--help -h
		Prints this help and exists
```

## ``s3-repository``

Uses `#!/bin/bash` as interpreter

```
$(basename $0) - Debian Repository on S3 (version $VERSION)

Usage $(basename 0) [OPTIONS]

OPTIONS can be one of:

    --configure
        Configures the S3 repository with the configured
        parameters
   
    --export)
        Export the package indexes
       
    -i|--include ".changes file"
        Includes the package specified in the .changes file

    --incoming
        Process the incoming directory

    -r|--remove package
        Removes package from repository

    -s|--sync
        Synchronize the S3 bucket with the local repository
            (local=$REPODIR => bucket=$BUCKET_NAME)

    -p|--purge-remote
        Like --sync, but removes files on remote server
        that aren't present locally. Use with caution!
```

## ``show-cert``

Uses `#!/usr/bin/bash` as interpreter

```
show-cert - no inline usage text available (see bin/show-cert)
```

## ``wpa-connect``

Uses `#!/bin/bash` as interpreter

```
$(basename $0) - cli wpa connection tool

Usage
$(basename $0) --ssid SSID --wpa-psk PASS --up
$(basename $0) --down

	--ssid
		wifi SSID
	--wpa-psk
		WPA PSK passphrase
	--up
		brings interface up
	--down
		brings interface down
```

## ``zipit``

Uses `#!/bin/sh` (Go stdlib via `go run`) as interpreter

```
zipit - Create a zip archive from a directory

Usage:
    zipit <filename.zip> <directory>

Options:
    -h, --help    Show this help message and exit.
```

