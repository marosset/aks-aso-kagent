#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bootstrap_dir="$repo_root/infra/bootstrap"
tf_cmd="${TF_CMD:-tofu}"

resource_group="$($tf_cmd -chdir="$bootstrap_dir" output -raw resource_group_name)"
cluster_name="$($tf_cmd -chdir="$bootstrap_dir" output -raw aks_name)"

az aks get-credentials --resource-group "$resource_group" --name "$cluster_name" --overwrite-existing
