SHELL := /bin/bash

BIN_DIR := bin
TESTS := $(sort $(wildcard tests/*_test.sh))

.PHONY: all check lint test docs install

all: check

lint:
	@set -euo pipefail; \
	shell_files=(); \
	for f in $(BIN_DIR)/* docs/gen etc/gcloud-ps1 tests/*_test.sh; do \
		[ -f "$$f" ] || continue; \
		if grep -q '^package main$$' "$$f" 2>/dev/null; then \
			continue; \
		fi; \
		head_line="$$(head -n 1 "$$f")"; \
		case "$$head_line" in \
			*bash*|*/sh) shell_files+=("$$f") ;; \
		esac; \
	done; \
	for f in "$${shell_files[@]}"; do \
		bash -n "$$f"; \
	done; \
	if command -v shellcheck >/dev/null 2>&1; then \
		shellcheck -S warning bin/agents-setup bin/gcloud-config bin/cloudbuid-emulator bin/connection-troubleshooter bin/launch-gc-vm docs/gen etc/gcloud-ps1 tests/*_test.sh; \
	else \
		echo "shellcheck not installed; skipping shellcheck" >&2; \
	fi
	@set -euo pipefail; \
	for f in $(BIN_DIR)/*; do \
		[ -f "$$f" ] || continue; \
		if grep -q '^package main$$' "$$f" 2>/dev/null; then \
			tmp="$$(mktemp --suffix=.go)"; \
			sed -n '/^package main$$/,$$p' "$$f" > "$$tmp"; \
			gofmt_out="$$(gofmt -l "$$tmp")"; \
			if [ -n "$$gofmt_out" ]; then \
				echo "gofmt needed on $$f" >&2; \
				gofmt -d "$$tmp" >&2; \
				rm -f "$$tmp"; \
				exit 1; \
			fi; \
			GO111MODULE=off go vet "$$tmp"; \
			rm -f "$$tmp"; \
		fi; \
	done

test:
	@set -euo pipefail; \
	for t in $(TESTS); do \
		echo "=== Running $$t ==="; \
		"$$t"; \
	done

check: lint test
	@set -euo pipefail; \
	for f in $(BIN_DIR)/*; do \
		[ -f "$$f" ] || continue; \
		name="$$(basename "$$f")"; \
		case "$$name" in \
			*.*) echo "FAIL: $$f must not have a file extension" >&2; exit 1 ;; \
		esac; \
		if [ ! -x "$$f" ]; then \
			echo "FAIL: $$f is not executable" >&2; exit 1; \
		fi; \
		if [ "$$(head -c 2 "$$f")" != "#!" ]; then \
			echo "FAIL: $$f is missing a #! shebang" >&2; exit 1; \
		fi; \
	done; \
	echo "All repository checks passed."

docs:
	./docs/gen > docs/README.md

install:
	./bin/path-manager --configure
	./bin/path-manager --add "$(CURDIR)/$(BIN_DIR)"
