#!/bin/bash
#
# Testes automatizados para bin/gcloud-config e etc/gcloud-ps1.
# Roda integralmente em um diretório temporário isolado com gcloud simulado.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL="$REPO_ROOT/bin/gcloud-config"
PS1_SCRIPT="$REPO_ROOT/etc/gcloud-ps1"

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

MOCK_BIN="$TMP_ROOT/mock-bin"
mkdir -p "$MOCK_BIN"

# Mock determinístico do gcloud que respeita CLOUDSDK_CONFIG
cat > "$MOCK_BIN/gcloud" <<'EOF'
#!/bin/bash
set -euo pipefail
cfg_dir="${CLOUDSDK_CONFIG:-$HOME/.config/gcloud}"
mkdir -p "$cfg_dir/configurations"
[ -f "$cfg_dir/active_config" ] || echo "default" > "$cfg_dir/active_config"
active="$(tr -d '[:space:]' < "$cfg_dir/active_config")"
cfg_file="$cfg_dir/configurations/config_${active}"

printf '%s|%s\n' "$cfg_dir" "$*" >> "${MOCK_GCLOUD_LOG:?}"

case "$*" in
"auth login --update-adc"*)
	echo '{"type":"authorized_user","client_id":"mock"}' > "$cfg_dir/application_default_credentials.json"
	if ! grep -q '^\[core\]' "$cfg_file" 2>/dev/null; then
		printf '[core]\n' >> "$cfg_file"
	fi
	if ! grep -q '^account = ' "$cfg_file" 2>/dev/null; then
		printf 'account = %s@example.com\n' "$(basename "$cfg_dir")" >> "$cfg_file"
	fi
	;;
"config set project "*)
	proj="${4}"
	if ! grep -q '^\[core\]' "$cfg_file" 2>/dev/null; then
		printf '[core]\n' >> "$cfg_file"
	fi
	if grep -q '^project = ' "$cfg_file" 2>/dev/null; then
		sed -i "s/^project = .*/project = $proj/" "$cfg_file"
	else
		printf 'project = %s\n' "$proj" >> "$cfg_file"
	fi
	;;
"config set compute/region "*)
	reg="${4}"
	printf '\n[compute]\nregion = %s\n' "$reg" >> "$cfg_file"
	;;
"auth application-default set-quota-project "*)
	proj="${4}"
	echo "quota=$proj" >> "$cfg_dir/quota.log"
	cat > "$cfg_dir/application_default_credentials.json" <<JSON
{
  "type": "authorized_user",
  "client_id": "mock",
  "quota_project_id": "$proj"
}
JSON
	;;
esac
EOF
chmod +x "$MOCK_BIN/gcloud"

export HOME="$TMP_ROOT/home"
export PATH="$MOCK_BIN:$REPO_ROOT/bin:$PATH"
export MOCK_GCLOUD_LOG="$TMP_ROOT/gcloud.log"
mkdir -p "$HOME/.config"
: > "$MOCK_GCLOUD_LOG"

PASS=0
FAIL=0

assert_eq() {
	local expected="$1" actual="$2" msg="$3"
	if [ "$expected" = "$actual" ]; then
		PASS=$((PASS + 1))
	else
		echo "FAIL: $msg" >&2
		echo "  esperado: '$expected'" >&2
		echo "  obtido:   '$actual'" >&2
		FAIL=$((FAIL + 1))
	fi
}

assert_contains() {
	local needle="$1" haystack="$2" msg="$3"
	if [[ "$haystack" == *"$needle"* ]]; then
		PASS=$((PASS + 1))
	else
		echo "FAIL: $msg" >&2
		echo "  esperava conter: '$needle'" >&2
		echo "  em: $haystack" >&2
		FAIL=$((FAIL + 1))
	fi
}

assert_fails() {
	local msg="$1"
	shift
	if "$@" >/dev/null 2>&1; then
		echo "FAIL: $msg (esperava erro, mas retornou 0)" >&2
		FAIL=$((FAIL + 1))
	else
		PASS=$((PASS + 1))
	fi
}

echo "==> 1. Help e recusa antes de migrar diretório real"
help_out="$("$TOOL" --help)"
assert_contains "gcloud-config - Gerenciador de perfis isolados" "$help_out" "--help imprime cabeçalho"

mkdir -p "$HOME/.config/gcloud/configurations"
echo "default" > "$HOME/.config/gcloud/active_config"
cat > "$HOME/.config/gcloud/configurations/config_default" <<'EOF'
[core]
account = pessoal@gmail.com
project = proj-pessoal
EOF
echo '{"type":"authorized_user"}' > "$HOME/.config/gcloud/application_default_credentials.json"

assert_fails "activate recusa quando ~/.config/gcloud ainda é diretório real" "$TOOL" activate arki1
assert_fails "create recusa quando ~/.config/gcloud ainda é diretório real" "$TOOL" create arki1 --no-login

echo "==> 2. init migra diretório existente para symlink e é idempotente"
"$TOOL" init pessoal >/dev/null
[ -L "$HOME/.config/gcloud" ] || { echo "FAIL: ~/.config/gcloud não virou symlink" >&2; FAIL=$((FAIL + 1)); }
assert_eq "$HOME/.config/gcloud-profiles/pessoal" "$(readlink -f "$HOME/.config/gcloud")" "symlink aponta para perfil pessoal"
assert_eq "pessoal (global)" "$("$TOOL" current)" "current reporta pessoal (global)"

init_again="$("$TOOL" init pessoal)"
assert_contains "já inicializado" "$init_again" "init é idempotente"

echo "==> 3. create cria perfis isolados com login, projeto, região e quota"
"$TOOL" create arki1 --project proj-arki1 --region us-central1 >/dev/null
[ -s "$HOME/.config/gcloud-profiles/arki1/application_default_credentials.json" ] || { echo "FAIL: ADC de arki1 não criado" >&2; FAIL=$((FAIL + 1)); }
assert_contains "proj-arki1" "$(cat "$HOME/.config/gcloud-profiles/arki1/quota.log")" "quota project configurado para arki1"

"$TOOL" create dooers --no-login >/dev/null
[ ! -e "$HOME/.config/gcloud-profiles/dooers/application_default_credentials.json" ] || { echo "FAIL: --no-login não deve criar ADC" >&2; FAIL=$((FAIL + 1)); }

assert_fails "create rejeita nome inválido com ../" "$TOOL" create ../escape --no-login
assert_fails "create rejeita perfil duplicado" "$TOOL" create arki1 --no-login

echo "==> 4. activate troca o symlink global atomicamente sem perder ADC"
"$TOOL" activate arki1 >/dev/null
assert_eq "$HOME/.config/gcloud-profiles/arki1" "$(readlink -f "$HOME/.config/gcloud")" "symlink global agora é arki1"
assert_eq "arki1 (global)" "$("$TOOL" current)" "current mostra arki1 (global)"

# Re-ativar pessoal e garantir que o ADC pessoal continua intacto
"$TOOL" activate pessoal >/dev/null
assert_eq "$HOME/.config/gcloud-profiles/pessoal" "$(readlink -f "$HOME/.config/gcloud")" "symlink global voltou para pessoal"
assert_contains "authorized_user" "$(cat "$HOME/.config/gcloud/application_default_credentials.json")" "ADC pessoal intacto"

echo "==> 5. shell-init + use isola CLOUDSDK_CONFIG só no shell sem alterar global"
eval "$("$TOOL" shell-init)"
gcloud-config use arki1
assert_eq "$HOME/.config/gcloud-profiles/arki1" "$CLOUDSDK_CONFIG" "CLOUDSDK_CONFIG exportado para arki1"
assert_eq "$HOME/.config/gcloud-profiles/pessoal" "$(readlink -f "$HOME/.config/gcloud")" "global permanece pessoal"
assert_eq "arki1 (shell)" "$(gcloud-config current)" "current mostra arki1 (shell)"
assert_eq "arki1" "$(gcloud-config current --short)" "current --short mostra arki1"

list_out="$(gcloud-config list)"
assert_contains "*      pessoal" "$list_out" "list marca pessoal como global (*)"
assert_contains ">      arki1" "$list_out" "list marca arki1 como shell (>)"
assert_contains "proj-arki1" "$list_out" "list lê projeto do perfil arki1"

echo "==> 6. etc/gcloud-ps1 respeita CLOUDSDK_CONFIG e não sobrescreve a variável"
# Executa em subshell para não poluir o PS1 do runner de teste
ps1_check="$(
	# shellcheck source=../etc/gcloud-ps1
	source "$PS1_SCRIPT"
	proj="$(__get_gcloud_config_property core project)"
	acc="$(__get_gcloud_config_property core account)"
	printf '%s|%s|%s\n' "$acc" "$proj" "$CLOUDSDK_CONFIG"
)"
assert_eq "arki1@example.com|proj-arki1|$HOME/.config/gcloud-profiles/arki1" "$ps1_check" "etc/gcloud-ps1 lê CLOUDSDK_CONFIG e preserva a variável"

gcloud-config use --global
assert_eq "" "${CLOUDSDK_CONFIG:-}" "use --global limpa CLOUDSDK_CONFIG"
assert_eq "pessoal (global)" "$(gcloud-config current)" "current voltou para pessoal (global)"

echo "==> 7. exec roda comando isolado e propaga código de saída"
exec_out="$(gcloud-config exec dooers -- bash -c 'echo "$CLOUDSDK_CONFIG"')"
assert_eq "$HOME/.config/gcloud-profiles/dooers" "$exec_out" "exec passa CLOUDSDK_CONFIG da dooers"
assert_eq "" "${CLOUDSDK_CONFIG:-}" "exec não vaza CLOUDSDK_CONFIG para o shell"
assert_fails "exec propaga exit code != 0" gcloud-config exec dooers -- bash -c 'exit 42'

echo "==> 8. login renova CLI + ADC e set-project sincroniza CLI + quota_project"
gcloud-config login dooers >/dev/null
[ -s "$HOME/.config/gcloud-profiles/dooers/application_default_credentials.json" ] || { echo "FAIL: login não criou ADC em dooers" >&2; FAIL=$((FAIL + 1)); }

# ADC sem quota_project_id aparece como "ok (sem quota)" no list
list_no_quota="$(gcloud-config list)"
assert_contains "dooers" "$list_no_quota" "list exibe dooers"
assert_contains "ok (sem quota)" "$list_no_quota" "list indica ADC sem quota_project_id"

# set-project --profile atualiza projeto e quota_project_id juntos
gcloud-config set-project proj-dooers --profile dooers >/dev/null
list_synced="$(gcloud-config list | grep 'dooers')"
assert_contains "proj-dooers" "$list_synced" "set-project --profile atualiza projeto"
assert_contains "ok" "$list_synced" "set-project --profile sincroniza quota"
if [[ "$list_synced" == *"quota:"* || "$list_synced" == *"sem quota"* ]]; then
	echo "FAIL: dooers deveria estar com ADC sincronizado ('ok'), obtido: $list_synced" >&2
	FAIL=$((FAIL + 1))
else
	PASS=$((PASS + 1))
fi

# Trocar apenas o projeto da CLI (sem quota) faz o list destacar a divergência
CLOUDSDK_CONFIG="$HOME/.config/gcloud-profiles/dooers" gcloud config set project proj-dooers-v2 >/dev/null
list_drift="$(gcloud-config list | grep 'dooers')"
assert_contains "ok (quota: proj-dooers)" "$list_drift" "list destaca divergência entre project e quota_project_id"

# set-project dentro de 'use' atualiza apenas o perfil do shell, preservando o global
gcloud-config use dooers
gcloud-config set-project proj-dooers-v2 >/dev/null
list_resynced="$(gcloud-config list | grep 'dooers')"
assert_contains "proj-dooers-v2" "$list_resynced" "set-project atualiza projeto no perfil do shell"
if [[ "$list_resynced" == *"quota:"* ]]; then
	echo "FAIL: dooers deveria estar resincronizado, obtido: $list_resynced" >&2
	FAIL=$((FAIL + 1))
else
	PASS=$((PASS + 1))
fi
assert_contains "proj-pessoal" "$(gcloud-config list | grep 'pessoal')" "set-project no shell não altera o perfil global"
gcloud-config use --global

# set-project em perfil sem ADC atualiza a CLI e emite aviso sem falhar
gcloud-config create sem-adc --no-login >/dev/null
warn_out="$(gcloud-config set-project proj-sem-adc --profile sem-adc 2>&1)"
assert_contains "ADC ausente" "$warn_out" "set-project avisa quando perfil não tem ADC"
assert_contains "proj-sem-adc" "$(gcloud-config list | grep 'sem-adc')" "set-project ainda grava projeto na CLI sem ADC"
gcloud-config delete sem-adc --force >/dev/null

echo "==> 9. delete protege perfis ativos e remove inativos"
assert_fails "delete recusa remover perfil global ativo" gcloud-config delete pessoal --force
gcloud-config use dooers
assert_fails "delete recusa remover perfil ativo no shell" gcloud-config delete dooers --force
gcloud-config use --global
gcloud-config delete dooers --force >/dev/null
[ ! -e "$HOME/.config/gcloud-profiles/dooers" ] || { echo "FAIL: dooers deveria ter sido removido" >&2; FAIL=$((FAIL + 1)); }

echo "==> 10. --configure é idempotente no ~/.bashrc"
gcloud-config --configure >/dev/null
gcloud-config --configure >/dev/null
rc_count="$(grep -c '#GCLOUD_CONFIG' "$HOME/.bashrc")"
assert_eq "1" "$rc_count" "--configure não duplica entrada no .bashrc"

echo "----------------------------------------"
echo "Resultado: $PASS passaram, $FAIL falharam."
[ "$FAIL" -eq 0 ]
