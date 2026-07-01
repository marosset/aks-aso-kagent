#!/usr/bin/env bash
set -euo pipefail

namespace="${NAMESPACE:-kagent}"
service_name="${KAGENT_UI_SERVICE:-kagent-ui}"
port="${PORT:-8080}"
url="http://127.0.0.1:${port}"
log_file="$(mktemp)"
port_forward_pid=""

cleanup() {
  if [[ -n "$port_forward_pid" ]] && kill -0 "$port_forward_pid" 2>/dev/null; then
    kill "$port_forward_pid" 2>/dev/null || true
    wait "$port_forward_pid" 2>/dev/null || true
  fi
  rm -f "$log_file"
}
trap cleanup EXIT

open_url() {
  if command -v code >/dev/null 2>&1 && code --open-url "$url" >/dev/null 2>&1; then
    return 0
  fi

  if command -v xdg-open >/dev/null 2>&1 && xdg-open "$url" >/dev/null 2>&1; then
    return 0
  fi

  if command -v open >/dev/null 2>&1 && open "$url" >/dev/null 2>&1; then
    return 0
  fi

  if command -v python3 >/dev/null 2>&1 && python3 -m webbrowser "$url" >/dev/null 2>&1; then
    return 0
  fi

  return 1
}

kubectl -n "$namespace" get "service/$service_name" >/dev/null

kubectl -n "$namespace" port-forward --address 127.0.0.1 "service/$service_name" "${port}:8080" >"$log_file" 2>&1 &
port_forward_pid="$!"

python3 - "$port" "$port_forward_pid" "$log_file" <<'PY'
import os
import socket
import sys
import time

port = int(sys.argv[1])
pid = int(sys.argv[2])
log_file = sys.argv[3]
deadline = time.monotonic() + 20

while time.monotonic() < deadline:
    try:
        os.kill(pid, 0)
    except OSError:
        with open(log_file, encoding="utf-8", errors="replace") as handle:
            sys.stderr.write(handle.read())
        raise SystemExit("port-forward exited before becoming ready")

    with socket.socket() as sock:
        sock.settimeout(0.2)
        try:
            sock.connect(("127.0.0.1", port))
            raise SystemExit(0)
        except OSError:
            time.sleep(0.2)

raise SystemExit("timed out waiting for port-forward to become ready")
PY

printf 'kagent dashboard is available at %s\n' "$url"
printf 'Press Ctrl-C to stop the port-forward.\n'

if open_url; then
  printf 'Opened %s using the first available local URL opener.\n' "$url"
else
  printf 'Could not open a browser automatically. Open %s manually.\n' "$url"
fi

wait "$port_forward_pid"