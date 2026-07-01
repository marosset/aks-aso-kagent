#!/usr/bin/env bash
set -euo pipefail

namespace="azureserviceoperator-system"
status_only="false"

if [[ "${1:-}" == "--status-only" ]]; then
  status_only="true"
fi

kubectl get pods -n "$namespace"

if [[ "$status_only" == "true" ]]; then
  exit 0
fi

kubectl wait --namespace "$namespace" --for=condition=Available deployment/azureserviceoperator-controller-manager --timeout=300s
