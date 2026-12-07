#!/bin/bash
#
# Testes automatizados para bin/agents-setup em diretório temporário isolado.
#

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL="$REPO_ROOT/bin/agents-setup"

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS=0
FAIL=0

assert_eq() {
	local expected="$1" actual="$2" msg="$3"
	if [ "$expected" = "$actual" ]; then
		PASS=$((PASS + 1))
	else
		echo "FAIL: $msg (esperado='$expected', obtido='$actual')" >&2
		FAIL=$((FAIL + 1))
	fi
}

assert_true() {
	local msg="$1"
	shift
	if "$@"; then
		PASS=$((PASS + 1))
	else
		echo "FAIL: $msg" >&2
		FAIL=$((FAIL + 1))
	fi
}

echo "==> 1. Help (-h / --help) sai com 0 sem efeitos colaterais"
HOME_EMPTY="$TMP_ROOT/home_help"
mkdir -p "$HOME_EMPTY"
help_out="$(HOME="$HOME_EMPTY" "$TOOL" --help)"
if [[ "$help_out" == *"agents-setup"* ]] && [[ "$help_out" == *"--harnesses"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: --help não retornou uso esperado" >&2
	FAIL=$((FAIL + 1))
fi
HOME="$HOME_EMPTY" "$TOOL" -h >/dev/null
PASS=$((PASS + 1))
assert_true "--help não deve criar .agents" test ! -e "$HOME_EMPTY/.agents"

echo "==> 2. Opção inválida falha com código != 0"
if HOME="$HOME_EMPTY" "$TOOL" --opcao-invalida >/dev/null 2>&1; then
	echo "FAIL: opção inválida deveria falhar" >&2
	FAIL=$((FAIL + 1))
else
	PASS=$((PASS + 1))
fi

echo "==> 3. --dry-run não modifica o sistema de arquivos"
HOME_DRY="$TMP_ROOT/home_dry"
mkdir -p "$HOME_DRY"
HOME="$HOME_DRY" "$TOOL" --dry-run --harnesses 2>/dev/null
assert_true "--dry-run não deve criar .agents" test ! -e "$HOME_DRY/.agents"
assert_true "--dry-run não deve criar .gemini" test ! -e "$HOME_DRY/.gemini"

echo "==> 4. Instalação limpa e idempotência"
HOME_CLEAN="$TMP_ROOT/home_clean"
mkdir -p "$HOME_CLEAN"
HOME="$HOME_CLEAN" "$TOOL" 2>/dev/null
assert_true ".agents deve ser symlink" test -L "$HOME_CLEAN/.agents"
assert_eq "$(readlink -f "$REPO_ROOT/etc/agents")" "$(readlink -f "$HOME_CLEAN/.agents")" "symlink deve apontar para etc/agents"
assert_true ".agents/AGENTS.md deve existir via symlink" test -f "$HOME_CLEAN/.agents/AGENTS.md"

# Rodar novamente não deve criar backups
HOME="$HOME_CLEAN" "$TOOL" install 2>/dev/null
backups_clean="$(find "$HOME_CLEAN" -maxdepth 1 -name '.agents.bak.*' | wc -l)"
assert_eq "0" "$backups_clean" "reexecução idempotente não deve criar backup"

echo "==> 5. Backup seguro quando ~/.agents já existe como diretório real"
HOME_BAK="$TMP_ROOT/home_bak"
mkdir -p "$HOME_BAK/.agents"
printf 'custom rule\n' > "$HOME_BAK/.agents/AGENTS.md"
HOME="$HOME_BAK" "$TOOL" 2>/dev/null
assert_true ".agents deve virar symlink" test -L "$HOME_BAK/.agents"
assert_eq "$(readlink -f "$REPO_ROOT/etc/agents")" "$(readlink -f "$HOME_BAK/.agents")" "symlink após backup deve apontar para etc/agents"
bak_dir="$(find "$HOME_BAK" -maxdepth 1 -name '.agents.bak.*' | head -n 1)"
assert_true "diretório de backup deve existir" test -n "$bak_dir"
assert_eq "custom rule" "$(cat "$bak_dir/AGENTS.md")" "conteúdo original deve ser preservado no backup"

echo "==> 6. Backup seguro quando ~/.agents é symlink para outro destino"
HOME_OTHER="$TMP_ROOT/home_other"
mkdir -p "$HOME_OTHER" "$TMP_ROOT/other_target"
ln -s "$TMP_ROOT/other_target" "$HOME_OTHER/.agents"
HOME="$HOME_OTHER" "$TOOL" 2>/dev/null
assert_eq "$(readlink -f "$REPO_ROOT/etc/agents")" "$(readlink -f "$HOME_OTHER/.agents")" "symlink deve ser atualizado para etc/agents"
bak_link="$(find "$HOME_OTHER" -maxdepth 1 -name '.agents.bak.*' | head -n 1)"
assert_true "symlink antigo deve ter sido movido para backup" test -L "$bak_link"

echo "==> 7. --harnesses configura symlinks globais preservando arquivos existentes"
HOME_HARN="$TMP_ROOT/home_harn"
mkdir -p "$HOME_HARN/.claude"
printf 'See @~/.agents/AGENTS.md\n' > "$HOME_HARN/.claude/CLAUDE.md"
HOME="$HOME_HARN" "$TOOL" --harnesses 2>/dev/null
assert_true ".gemini/GEMINI.md deve ser symlink" test -L "$HOME_HARN/.gemini/GEMINI.md"
assert_true ".config/opencode/AGENTS.md deve ser symlink" test -L "$HOME_HARN/.config/opencode/AGENTS.md"
assert_true ".claude/CLAUDE.md deve ser symlink" test -L "$HOME_HARN/.claude/CLAUDE.md"
claude_bak="$(find "$HOME_HARN/.claude" -maxdepth 1 -name 'CLAUDE.md.bak.*' | head -n 1)"
assert_true "CLAUDE.md anterior deve ter backup" test -f "$claude_bak"

echo "==> 8. status reporta [OK] após instalação completa"
status_out="$(HOME="$HOME_HARN" "$TOOL" status)"
for label in "agents-dir" "gemini" "opencode" "claude"; do
	if [[ "$status_out" == *"$label"*"[OK]"* ]]; then
		PASS=$((PASS + 1))
	else
		echo "FAIL: status deveria mostrar $label [OK]" >&2
		FAIL=$((FAIL + 1))
	fi
done

echo ""
echo "Resumo: $PASS passou, $FAIL falhou"
[ "$FAIL" -eq 0 ]
