#!/bin/bash
#
# Testes automatizados para bin/zipit em diretório temporário isolado.
#

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL="$REPO_ROOT/bin/zipit"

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

echo "==> 1. Help (-h / --help) sai com 0 sem efeitos colaterais"
help_out="$("$TOOL" --help)"
if [[ "$help_out" == *"zipit <filename.zip> <directory>"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: --help não retornou uso esperado" >&2
	FAIL=$((FAIL + 1))
fi
"$TOOL" -h >/dev/null
PASS=$((PASS + 1))

echo "==> 2. Erros de uso e diretório inexistente"
if "$TOOL" >/dev/null 2>&1; then
	echo "FAIL: sem argumentos deveria falhar" >&2
	FAIL=$((FAIL + 1))
else
	PASS=$((PASS + 1))
fi

if "$TOOL" "$TMP_ROOT/nope.zip" "$TMP_ROOT/nao-existe" >/dev/null 2>&1; then
	echo "FAIL: diretório inexistente deveria falhar" >&2
	FAIL=$((FAIL + 1))
else
	PASS=$((PASS + 1))
fi
[ ! -e "$TMP_ROOT/nope.zip" ] && PASS=$((PASS + 1)) || { echo "FAIL: criou zip vazio em falha" >&2; FAIL=$((FAIL + 1)); }

echo "==> 3. Compacta diretório aninhado preservando estrutura e conteúdo"
mkdir -p "$TMP_ROOT/src/sub" "$TMP_ROOT/src/empty"
printf 'conteudo a\n' > "$TMP_ROOT/src/a.txt"
printf 'conteudo b\n' > "$TMP_ROOT/src/sub/b.txt"

(
	cd "$TMP_ROOT"
	"$TOOL" out.zip src 2>"$TMP_ROOT/zipit.log"
)

[ -s "$TMP_ROOT/out.zip" ] && PASS=$((PASS + 1)) || { echo "FAIL: out.zip não foi criado" >&2; FAIL=$((FAIL + 1)); }

# Verifica via stdlib zipfile do Python 3 (sem depender de unzip externo)
names="$(python3 -c '
import sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as zf:
    print("\n".join(sorted(zf.namelist())))
    assert zf.read("src/a.txt") == b"conteudo a\n"
    assert zf.read("src/sub/b.txt") == b"conteudo b\n"
' "$TMP_ROOT/out.zip")"

expected_names=$'src/\nsrc/a.txt\nsrc/empty/\nsrc/sub/\nsrc/sub/b.txt'
assert_eq "$expected_names" "$names" "entradas do zip preservam diretórios e arquivos"

echo "==> 4. Auto-exclusão quando o zip de saída fica dentro do diretório de origem"
"$TOOL" "$TMP_ROOT/src/inside.zip" "$TMP_ROOT/src" 2>/dev/null
inside_names="$(python3 -c '
import sys, zipfile
with zipfile.ZipFile(sys.argv[1]) as zf:
    print("\n".join(zf.namelist()))
' "$TMP_ROOT/src/inside.zip")"
if [[ "$inside_names" != *"inside.zip"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: zipit incluiu o próprio arquivo de saída no zip" >&2
	FAIL=$((FAIL + 1))
fi

echo "----------------------------------------"
echo "Resultado: $PASS passaram, $FAIL falharam."
[ "$FAIL" -eq 0 ]
