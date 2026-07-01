#!/usr/bin/env bash
set -euo pipefail

missing=0

for cmd in az kubectl helm tofu python3; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    printf 'missing required command: %s\n' "$cmd" >&2
    missing=1
  fi
done

if [[ "$missing" -ne 0 ]]; then
  exit 1
fi

az account show --output table
