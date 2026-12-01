#!/bin/bash
#
# Testes automatizados para bin/base64url.
#

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL="$REPO_ROOT/bin/base64url"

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

echo "==> 1. Help (-h / --help) sai com 0"
help_out="$("$TOOL" --help)"
if [[ "$help_out" == *"URL-safe Base64"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: --help não retornou descrição esperada" >&2
	FAIL=$((FAIL + 1))
fi
"$TOOL" -h >/dev/null
PASS=$((PASS + 1))

echo "==> 2. Encode e decode padrão URL-safe (+ e / viram - e _)"
# Bytes que geram '+' e '/' no base64 padrão: 0xfb 0xff 0xbf -> "+/+/" -> "-_-_"
raw_hex="$(printf '\xfb\xff\xbf' | "$TOOL")"
assert_eq "-_-_" "$raw_hex" "encode URL-safe usa - e _"

decoded_hex="$(printf '%s' "$raw_hex" | "$TOOL" --decode | od -An -tx1 | tr -d ' \n')"
assert_eq "fbffbf" "$decoded_hex" "decode URL-safe restaura bytes binários"

echo "==> 3. Decode com e sem padding (=), e com quebras de linha"
enc_hello="$(printf 'hello world' | "$TOOL")"
assert_eq "aGVsbG8gd29ybGQ=" "$enc_hello" "encode de texto"

dec_padded="$(printf '%s\n' "$enc_hello" | "$TOOL" -d)"
assert_eq "hello world" "$dec_padded" "decode com padding e newline"

dec_unpadded="$(printf 'aGVsbG8gd29ybGQ' | "$TOOL" -d)"
assert_eq "hello world" "$dec_unpadded" "decode sem padding"

echo "==> 4. Entrada inválida e flags desconhecidas retornam erro != 0"
if "$TOOL" --flag-inexistente >/dev/null 2>&1; then
	echo "FAIL: flag inválida deveria falhar" >&2
	FAIL=$((FAIL + 1))
else
	PASS=$((PASS + 1))
fi

if printf '!!!invalid!!!' | "$TOOL" -d >/dev/null 2>&1; then
	echo "FAIL: base64 inválido deveria falhar" >&2
	FAIL=$((FAIL + 1))
else
	PASS=$((PASS + 1))
fi

echo "----------------------------------------"
echo "Resultado: $PASS passaram, $FAIL falharam."
[ "$FAIL" -eq 0 ]
