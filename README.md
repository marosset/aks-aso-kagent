# AKS, ASO, kagent, Foundry, and MCP examples

This repository contains infrastructure-as-code examples for running kagent on AKS with Microsoft Foundry models provisioned by Azure Service Operator (ASO). The demo uses Azure Workload Identity for model authentication; no Foundry API key is required. It also includes a small agent-to-agent flow where an AKS platform advisor delegates incident triage to a specialist peer agent before responding.

The examples are intentionally split into two layers:

- `infra/bootstrap`: OpenTofu-compatible HCL for the AKS cluster, ASO identity, ASO installation, and related bootstrap wiring.
- `infra/kustomize`: Kubernetes manifests for ASO-managed Azure resources and kagent resources.

## Prerequisites

- Azure CLI logged in to the target subscription.
- OpenTofu available as `tofu`.
- `kubectl`, `helm`, and `python3`.
- Permission to create AKS clusters, managed identities, role assignments, and Microsoft Foundry / Cognitive Services resources in the target subscription.
- Quota for `gpt-4.1-nano` in `uksouth`, or updates to the model/location values before applying the Foundry manifests.

If the machine identity running OpenTofu cannot create role assignments, an operator with RBAC permissions must grant the ASO managed identity these roles on the demo resource group after bootstrap creates the identity:

- `Contributor`, so ASO can create and manage Azure resources in the group.
- `Role Based Access Control Administrator`, so ASO can reconcile the example `RoleAssignment` that grants the kagent agent identity access to Foundry.

The ASO identity principal ID and resource group name are available after bootstrap starts:

```bash
ARM_USE_MSI=true tofu -chdir=infra/bootstrap state show azurerm_user_assigned_identity.aso
ARM_USE_MSI=true tofu -chdir=infra/bootstrap output resource_group_name
```

Terraform users can run the same Make targets with `TF_CMD=terraform`.

## Quick start

1. Copy and edit the bootstrap variables.

   ```bash
   cp infra/bootstrap/terraform.tfvars.example infra/bootstrap/terraform.tfvars
   $EDITOR infra/bootstrap/terraform.tfvars
   ```

2. Create the AKS cluster and install ASO.

   ```bash
   make init
   make plan
   make apply
   make kubeconfig
   ./scripts/wait-for-aso.sh
   ```

   If OpenTofu fails on `Microsoft.Authorization/roleAssignments/write`, create the ASO role assignments from an account that can manage Azure RBAC, import the `Contributor` assignment into OpenTofu state, and rerun `make apply`. See [docs/troubleshooting.md](docs/troubleshooting.md).

3. Review and, if needed, edit the Kustomize values in `infra/kustomize/aso-foundry/kustomization.yaml`.

   ```bash
   make render-aso-values
   ```

4. Apply ASO-managed Foundry resources.

   ```bash
   make apply-aso
   ./scripts/wait-for-foundry.sh
   ```

5. Install kagent from the Foundry branch image/chart.

   The kagent Foundry backend merged into kagent via PR [`kagent-dev/kagent#2091`](https://github.com/kagent-dev/kagent/pull/2091) and is available in kagent `main` (and the 0.10.x release). These examples use images built from kagent `main`, published to GHCR under `ghcr.io/marosset/kagent/kagent-dev/kagent/*` with tag `kagent-foundry-main-446cfcf7`. Install from a kagent `main` checkout's `helm` directory, or the published kagent chart. See `infra/kagent-install` for the install values and command.

6. Apply the kagent model, MCP server, and agent-to-agent examples.

   ```bash
   make apply-kagent
   ./scripts/smoke-test-agent.sh
   make invoke-agent
   ```

   To send a custom prompt:

   ```bash
   ./scripts/invoke-agent.sh "What does AKS Workload Identity require on a pod and service account?"
   ```

   To open the kagent dashboard:

   ```bash
   make dashboard
   ```

## Image and chart hosting

The examples use public GHCR images under `ghcr.io/marosset/kagent/kagent-dev/kagent/*` built from kagent [`main`](https://github.com/kagent-dev/kagent/tree/main) (Foundry support merged via PR #2091).

See [infra/kagent-install/README.md](infra/kagent-install/README.md) for the install placeholder.

## Defaults

- Region: `uksouth`
- Foundry model: `gpt-4.1-nano`
- Deployment name: `gpt-4-1-nano`
- Workload Identity agents: `aks-platform-advisor`, `aks-triage-specialist`
- kagent image tag: `kagent-foundry-main-446cfcf7`
- First MCP server: Microsoft Learn MCP at `https://learn.microsoft.com/api/mcp`
- ASO release target: `v2.20.0`

## Authentication options

The Foundry account is configured with `disableLocalAuth: true`, so the demo avoids account keys entirely. The Foundry `ModelConfig` sets no `apiKeySecret`, so the Go runtime authenticates implicitly with Azure Workload Identity via `DefaultAzureCredential`. Each agent wires the identity through the generic deployment fields (pod label `azure.workload.identity/use` and ServiceAccount annotation `azure.workload.identity/client-id`), and both agents share the same ASO-managed user-assigned identity with separate federated identity credentials for their generated service accounts.

**Alternative: API-key auth.** This demo intentionally uses Workload Identity only. If you instead want key-based auth, set `disableLocalAuth: false` on the Foundry account and add an `apiKeySecret` (plus key) to the `foundry` block of the `ModelConfig` referencing a Secret that holds the Foundry key. When `apiKeySecret` is present the runtime uses the key and skips `DefaultAzureCredential`, so the pod label and ServiceAccount annotation are no longer required. This path is not wired up here.

## Cleanup

Destroying the bootstrap stack deletes the AKS cluster and any bootstrap-managed identities and role assignments. ASO-managed Azure resources should be deleted deliberately by removing the ASO resources, or detached first with `serviceoperator.azure.com/reconcile-policy: detach-on-delete` if you want the Azure resources retained.

See [docs/walkthrough.md](docs/walkthrough.md) and [docs/troubleshooting.md](docs/troubleshooting.md) for the longer flow.
