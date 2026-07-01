#!/usr/bin/env bash
set -euo pipefail

namespace="${NAMESPACE:-kagent-demo}"
agent_names="${AGENT_NAMES:-aks-platform-advisor aks-triage-specialist}"

kubectl get modelconfig,remotemcpserver,agent -n "$namespace"

printf '\nChecking generated ServiceAccount and pod workload identity hints when available...\n'
for agent_name in $agent_names; do
	printf '\n== %s ==\n' "$agent_name"
	kubectl get serviceaccount -n "$namespace" "$agent_name" -o yaml || true
	kubectl get pods -n "$namespace" -l "app.kubernetes.io/name=$agent_name" -o yaml | grep -E 'azure.workload.identity/use|serviceAccountName' || true
done

printf '\nInvoke the agent through your kagent API or UI and ask a Microsoft Learn-grounded question, for example:\n'
printf '  What does AKS Workload Identity require on a pod and service account?\n'
