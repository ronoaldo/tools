#!/bin/bash
#
# Testes automatizados para as correções em bin/ e geração segura em docs/gen.
#

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS=0
FAIL=0

assert_ok() {
	local msg="$1"
	shift
	if "$@" >/dev/null 2>&1; then
		PASS=$((PASS + 1))
	else
		echo "FAIL: $msg" >&2
		FAIL=$((FAIL + 1))
	fi
}

echo "==> 1. --help sai com 0 e sem efeitos colaterais nos scripts corrigidos"
assert_ok "controller-mapper --help" "$REPO_ROOT/bin/controller-mapper" --help
assert_ok "connection-troubleshooter --help" "$REPO_ROOT/bin/connection-troubleshooter" --help
assert_ok "launch-gc-vm --help" "$REPO_ROOT/bin/launch-gc-vm" --help
(
	cd "$TMP_ROOT"
	# cloudbuid-emulator --help deve funcionar mesmo sem ./cloudbuild.yaml no diretório
	assert_ok "cloudbuid-emulator --help sem cloudbuild.yaml" "$REPO_ROOT/bin/cloudbuid-emulator" --help
)
assert_ok "docs/gen --help" "$REPO_ROOT/docs/gen" --help

echo "==> 2. launch-gc-vm usage() não usa mais o sufixo .sh"
launch_help="$("$REPO_ROOT/bin/launch-gc-vm" --help)"
if [[ "$launch_help" != *".sh"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: launch-gc-vm --help ainda cita .sh: $launch_help" >&2
	FAIL=$((FAIL + 1))
fi

echo "==> 3. controller-mapper trata ImportError sem NameError de sys"
no_evdev_dir="$TMP_ROOT/no-evdev"
mkdir -p "$no_evdev_dir"
printf 'raise ImportError("mock missing evdev")\n' > "$no_evdev_dir/evdev.py"
set +e
err_out="$(PYTHONPATH="$no_evdev_dir" timeout 5s python3 "$REPO_ROOT/bin/controller-mapper" 2>&1)"
rc=$?
set -e
if [ "$rc" -eq 1 ] && [[ "$err_out" == *"Erro ao iniciar: evdev não instalado"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: controller-mapper sem evdev falhou inesperado (rc=$rc): $err_out" >&2
	FAIL=$((FAIL + 1))
fi

echo "==> 4. .gitmodules usa URL HTTPS"
if grep -q 'url = https://github.com/apenwarr/xclipsync' "$REPO_ROOT/.gitmodules"; then
	PASS=$((PASS + 1))
else
	echo "FAIL: .gitmodules não usa HTTPS" >&2
	FAIL=$((FAIL + 1))
fi

echo "==> 5. docs/gen roda de qualquer diretório sem travar ou vazar ../"
docs_out="$(cd "$TMP_ROOT" && "$REPO_ROOT/docs/gen")"
if [[ "$docs_out" == *"## \`\`gcloud-config\`\`"* ]] && [[ "$docs_out" == *"## \`\`zipit\`\`"* ]] && [[ "$docs_out" != *"../bin/"* ]] && [[ "$docs_out" != *"## \`\`gmail\`\`"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: saída de docs/gen inesperada" >&2
	FAIL=$((FAIL + 1))
fi

echo "==> 6. connection-troubleshooter usa HOST informado e mktemp"
mock_bin="$TMP_ROOT/mock-bin"
mkdir -p "$mock_bin"
cat > "$mock_bin/curl" <<'EOF'
#!/bin/bash
if [[ "$*" == *"ipinfo.io"* ]]; then
	echo '{"ip":"1.2.3.4","country":"BR","org":"MockISP"}'
else
	printf '200 '
fi
EOF
cat > "$mock_bin/dig" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "${MOCK_DIG_LOG:?}"
echo "93.184.216.34"
EOF
cat > "$mock_bin/jq" <<'EOF'
#!/bin/bash
echo "mock"
EOF
cat > "$mock_bin/sleep" <<'EOF'
#!/bin/bash
exit 0
EOF
chmod +x "$mock_bin"/{curl,dig,jq,sleep}
: > "$TMP_ROOT/dig.log"
ct_out="$(PATH="$mock_bin:$PATH" MOCK_DIG_LOG="$TMP_ROOT/dig.log" "$REPO_ROOT/bin/connection-troubleshooter" example.org)"
if grep -q 'example.org' "$TMP_ROOT/dig.log" && [[ "$ct_out" == *"Diagnosing connection using example.org"* ]] && [[ "$ct_out" == *"11 succeeded"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: connection-troubleshooter não usou example.org: $ct_out" >&2
	FAIL=$((FAIL + 1))
fi

echo "==> 7. cloudbuid-emulator aceita YAML alternativo e não vaza diretório HOME"
cat > "$mock_bin/yq" <<'EOF'
#!/bin/bash
echo "mock"
EOF
cat > "$mock_bin/docker" <<'EOF'
#!/bin/bash
echo "mock docker: $*"
EOF
chmod +x "$mock_bin"/{yq,docker}
printf 'steps: []\n' > "$TMP_ROOT/custom.yaml"
cb_out="$(cd "$TMP_ROOT" && PATH="$mock_bin:$PATH" "$REPO_ROOT/bin/cloudbuid-emulator" "$TMP_ROOT/custom.yaml")"
if [[ "$cb_out" == *"Execution finished with 1 steps"* ]] && [[ "$cb_out" != *"Home state preserved"* ]]; then
	PASS=$((PASS + 1))
else
	echo "FAIL: cloudbuid-emulator inesperado: $cb_out" >&2
	FAIL=$((FAIL + 1))
fi

echo "----------------------------------------"
echo "Resultado: $PASS passaram, $FAIL falharam."
[ "$FAIL" -eq 0 ]
