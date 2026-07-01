#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bootstrap_dir="$repo_root/infra/bootstrap"
kustomization="$repo_root/infra/kustomize/aso-foundry/kustomization.yaml"
tf_cmd="${TF_CMD:-tofu}"

replace_literal_in_file() {
  local file="$1"
  local key="$2"
  local value="$3"
  local escaped
  escaped="$(printf '%s' "$value" | sed 's/[&/]/\\&/g')"
  sed -i "s/^      - ${key}=.*/      - ${key}=${escaped}/" "$file"
}

replace_literal() {
  replace_literal_in_file "$kustomization" "$1" "$2"
}

subscription_id="$($tf_cmd -chdir="$bootstrap_dir" output -raw subscription_id)"
resource_group_name="$($tf_cmd -chdir="$bootstrap_dir" output -raw resource_group_name)"
location="$($tf_cmd -chdir="$bootstrap_dir" output -raw location)"
oidc_issuer="$($tf_cmd -chdir="$bootstrap_dir" output -raw aks_oidc_issuer_url)"

suffix="${resource_group_name##*-}"
foundry_account_name="foundry-aks-aso-kagent-${suffix}"

replace_literal subscriptionId "$subscription_id"
replace_literal resourceGroupName "$resource_group_name"
replace_literal location "$location"
replace_literal aksOidcIssuer "$oidc_issuer"
replace_literal foundryAccountName "$foundry_account_name"

printf 'Updated %s from bootstrap outputs.\n' "$kustomization"