# Walkthrough

## 1. Configure bootstrap variables

Create `infra/bootstrap/terraform.tfvars` from the example file and set at least `subscription_id` and `tenant_id`.

```bash
cp infra/bootstrap/terraform.tfvars.example infra/bootstrap/terraform.tfvars
$EDITOR infra/bootstrap/terraform.tfvars
```

## 2. Bootstrap AKS and ASO

```bash
make init
make plan
make apply
make kubeconfig
./scripts/wait-for-aso.sh
```

If `make apply` cannot create role assignments, use an account with RBAC permissions to grant the generated ASO identity `Contributor` and `Role Based Access Control Administrator` on the bootstrap resource group. Import the `Contributor` assignment into OpenTofu state before rerunning `make apply`; the RBAC administrator assignment is needed later when ASO reconciles the example Foundry access role assignment.

## 3. Configure Foundry resource values

Review `infra/kustomize/aso-foundry/kustomization.yaml`. The defaults target `uksouth`, `gpt-4.1-nano`, and deployment name `gpt-4-1-nano`.

The resource group name should match the OpenTofu output `resource_group_name`. The default prefix keeps these aligned if you do not change names.

```bash
make render-aso-values
```

## 4. Apply ASO-managed resources

```bash
make apply-aso
./scripts/wait-for-foundry.sh
```

## 5. Install kagent

Install kagent using images and the chart from kagent `main`. The Foundry backend merged into kagent via PR [`kagent-dev/kagent#2091`](https://github.com/kagent-dev/kagent/pull/2091) and is available in kagent `main` (and the 0.10.x release). Point `KAGENT_CHART_ROOT` at a kagent `main` checkout's `helm` directory.

```bash
export KAGENT_CHART_ROOT="${KAGENT_CHART_ROOT:-$HOME/src/github.com/kagent-dev/kagent/helm}"
helm repo add oauth2-proxy https://oauth2-proxy.github.io/manifests
helm repo update oauth2-proxy
helm dependency build "$KAGENT_CHART_ROOT/kagent-crds"
helm upgrade --install kagent-crds "$KAGENT_CHART_ROOT/kagent-crds" \
	--namespace kagent \
	--create-namespace
helm dependency build "$KAGENT_CHART_ROOT/kagent"
helm upgrade --install kagent "$KAGENT_CHART_ROOT/kagent" \
	--namespace kagent \
	--create-namespace \
	--values infra/kagent-install/values.ghcr.example.yaml
```

## 6. Apply the kagent examples

```bash
make apply-kagent
./scripts/smoke-test-agent.sh
make invoke-agent
```

`make apply-kagent` first runs `scripts/render-kagent-values.sh`, which reads the managed-identity client ID from the ASO-generated `kagent-foundry-identity` ConfigMap and writes it into each agent's `azure.workload.identity/client-id` ServiceAccount annotation. Run it after the ASO layer has reconciled.

The demo creates two agents: `aks-platform-advisor` and `aks-triage-specialist`. Their Foundry `ModelConfig` sets no `apiKeySecret`, so the Go runtime authenticates implicitly with Azure Workload Identity via `DefaultAzureCredential` (PR [`kagent-dev/kagent#2091`](https://github.com/kagent-dev/kagent/pull/2091)). Each agent wires the identity through the generic `deployment` fields — the pod label `azure.workload.identity/use: "true"` and the ServiceAccount annotation `azure.workload.identity/client-id` — rather than any Foundry-specific `ModelConfig` field. The advisor has an agent tool reference to the specialist, so troubleshooting prompts exercise kagent's agent-to-agent path before the advisor synthesizes the final response.

Microsoft Learn MCP is included because it does not require tenant-specific secrets and gives both agents current documentation grounding.

Use `./scripts/invoke-agent.sh "your question"` to call the Workload Identity chatbot demo directly through the agent's A2A endpoint. The script starts a temporary port-forward, sends a blocking `message/send` request, prints tool calls, and then cleans up the port-forward.

Use `make dashboard` to port-forward the kagent UI service and open `http://127.0.0.1:8080`. Keep that command running while you use the dashboard; press Ctrl-C to stop the port-forward.
