#!/usr/bin/env bash
set -euo pipefail

namespace="${NAMESPACE:-kagent-demo}"
agent_name="${AGENT_NAME:-aks-platform-advisor}"
port="${PORT:-18080}"
timeout_seconds="${TIMEOUT_SECONDS:-300}"
prompt="${1:-${PROMPT:-Delegate once to your AKS triage specialist peer about a kagent pod that cannot authenticate with AKS Workload Identity, then give me a five-step field checklist and the first misconfiguration to check.}}"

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

kubectl -n "$namespace" get "service/$agent_name" >/dev/null

kubectl -n "$namespace" port-forward --address 127.0.0.1 "service/$agent_name" "${port}:8080" >"$log_file" 2>&1 &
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

PROMPT="$prompt" URL="http://127.0.0.1:${port}/" TIMEOUT_SECONDS="$timeout_seconds" python3 <<'PY'
import json
import os
import textwrap
import urllib.request
import uuid

prompt = os.environ["PROMPT"]
url = os.environ["URL"]
timeout_seconds = int(os.environ["TIMEOUT_SECONDS"])
message_id = f"demo-{uuid.uuid4()}"

payload = {
    "jsonrpc": "2.0",
    "id": f"request-{message_id}",
    "method": "message/send",
    "params": {
        "message": {
            "kind": "message",
            "messageId": message_id,
            "role": "user",
            "parts": [{"kind": "text", "text": prompt}],
        },
        "configuration": {"acceptedOutputModes": ["text"], "blocking": True},
    },
}

request = urllib.request.Request(
    url,
    data=json.dumps(payload).encode(),
    headers={"content-type": "application/json"},
)

with urllib.request.urlopen(request, timeout=timeout_seconds) as response:
    body = response.read().decode()
    data = json.loads(body)

if "error" in data:
    print(json.dumps(data["error"], indent=2))
    raise SystemExit(1)

messages = data.get("result", {}).get("history", [])
tool_calls = []
for message in messages:
    for part in message.get("parts", []):
        value = part.get("data")
        if part.get("kind") == "data" and isinstance(value, dict) and value.get("name"):
            tool_calls.append(value["name"])

final_text = ""
for message in reversed(messages):
    text_parts = [part.get("text", "") for part in message.get("parts", []) if part.get("kind") == "text"]
    if text_parts:
        final_text = "\n".join(text_parts)
        break

print("kagent Foundry Workload Identity demo")
print("=" * 38)
print()
print("Question")
print("--------")
print(textwrap.fill(prompt, width=88))
print()
print("Result")
print("------")
print(f"HTTP status: {response.status}")
print("Tool calls:  " + (", ".join(tool_calls) if tool_calls else "none"))
print()
print("Answer")
print("------")
print(final_text or json.dumps(data.get("result", {}), indent=2)[:4000])
PY