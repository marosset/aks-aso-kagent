#!/usr/bin/env bash
set -euo pipefail

# Fills the Azure Workload Identity client-id annotation on the kagent agents
# from the ASO-generated kagent-foundry-identity ConfigMap.
#
# PR kagent-dev/kagent#2091 makes Foundry auth implicit: the ModelConfig no
# longer carries the identity, so each agent must set the client-id on its
# ServiceAccount annotation via the generic deployment fields. This value is
# only known after ASO reconciles the user-assigned identity, so run this
# after `make apply-aso` / wait-for-foundry and before `make apply-kagent`.

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
agents_dir="$repo_root/infra/kustomize/kagent-agents"
namespace="${NAMESPACE:-kagent-demo}"
configmap="${IDENTITY_CONFIGMAP:-kagent-foundry-identity}"

client_id="$(kubectl -n "$namespace" get configmap "$configmap" -o jsonpath='{.data.clientId}' 2>/dev/null || true)"

if [[ -z "$client_id" ]]; then
  printf 'error: could not read clientId from configmap %s/%s.\n' "$namespace" "$configmap" >&2
  printf 'Apply the ASO layer and wait for the identity to reconcile first (make apply-aso && ./scripts/wait-for-foundry.sh).\n' >&2
  exit 1
fi

for agent_file in "$agents_dir"/agent-*.yaml; do
  # Match the annotation key through end of line so this works whether the value
  # is still the unresolved YAML alias placeholder or a previously-filled id.
  sed -i -E "s|(azure\.workload\.identity/client-id:).*|\1 \"${client_id}\"|" "$agent_file"
  printf 'Set client-id %s in %s\n' "$client_id" "$agent_file"
done
