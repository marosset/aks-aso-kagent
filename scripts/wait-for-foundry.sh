#!/usr/bin/env bash
set -euo pipefail

namespace="${NAMESPACE:-kagent-demo}"
status_only="false"

if [[ "${1:-}" == "--status-only" ]]; then
  status_only="true"
fi

kubectl get -n "$namespace" resourcegroups.resources.azure.com,accounts.cognitiveservices.azure.com,projects.cognitiveservices.azure.com,deployments.cognitiveservices.azure.com,userassignedidentities.managedidentity.azure.com,federatedidentitycredentials.managedidentity.azure.com,roleassignments.authorization.azure.com

if [[ "$status_only" == "true" ]]; then
  exit 0
fi

for resource in \
  resourcegroup.resources.azure.com/rg-aks-aso-kagent \
  account.cognitiveservices.azure.com/foundry-account \
  project.cognitiveservices.azure.com/foundry-project \
  deployment.cognitiveservices.azure.com/gpt-4-1-nano \
  userassignedidentity.managedidentity.azure.com/kagent-foundry-identity \
  federatedidentitycredential.managedidentity.azure.com/kagent-foundry-agent-fic \
  federatedidentitycredential.managedidentity.azure.com/kagent-triage-specialist-fic \
  roleassignment.authorization.azure.com/kagent-foundry-openai-user; do
  kubectl wait -n "$namespace" --for=condition=Ready "$resource" --timeout=900s
done
