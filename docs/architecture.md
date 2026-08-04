# Architecture

The repository uses a two-layer IaC model.

## Bootstrap layer

`infra/bootstrap` creates the platform required before ASO can reconcile Azure resources:

- Azure resource group.
- AKS cluster with OIDC issuer and Workload Identity enabled.
- User-assigned managed identity for ASO.
- Federated identity credential for the ASO service account.
- Resource-group-scoped Contributor assignment for the ASO identity.
- cert-manager and Azure Service Operator installed with Helm.

OpenTofu owns this layer because ASO needs a cluster, identity, and permissions before it can do useful work.

## ASO and application layer

`infra/kustomize/aso-foundry` contains Kubernetes custom resources that ASO reconciles into Azure resources:

- A Kubernetes representation of the bootstrap resource group, annotated with `serviceoperator.azure.com/reconcile-policy: detach-on-delete`.
- A Foundry-capable Cognitive Services account.
- A Foundry project.
- A model deployment for `gpt-4.1-nano`.
- A user-assigned identity for the example kagent agent.
- Federated identity credentials for the generated kagent service accounts.
- Role assignments for Foundry access.

`infra/kustomize/kagent-agents` contains kagent resources:

- `ModelConfig` using provider `Foundry` with implicit authentication (no `apiKeySecret`, so the Go runtime uses Azure Workload Identity via `DefaultAzureCredential`). Setting an `apiKeySecret` on the `foundry` block instead selects key-based auth and bypasses Workload Identity; this demo does not use that path.
- `RemoteMCPServer` pointing at Microsoft Learn MCP.
- `aks-triage-specialist`, a declarative Go agent that performs focused AKS incident triage with Microsoft Learn MCP grounding.
- `aks-platform-advisor`, a declarative Go agent that uses the triage specialist as an agent tool and synthesizes the operator-facing response.

## Identity flow

1. OpenTofu creates AKS with an OIDC issuer and Workload Identity enabled.
2. OpenTofu creates the ASO identity and federates it with the ASO service account.
3. ASO creates an example-agent identity and federates it with the kagent-generated service accounts for both demo agents.
4. Each agent manifest wires Workload Identity through the generic deployment fields: the pod label `azure.workload.identity/use: "true"` and the ServiceAccount annotation `azure.workload.identity/client-id`. `scripts/render-kagent-values.sh` fills the client-id from the ASO-generated `kagent-foundry-identity` ConfigMap.
5. Each agent runtime gets an Entra token through Azure Workload Identity and calls the Foundry deployment.
6. The platform advisor can call the triage specialist through kagent's `Agent` tool type, exercising agent-to-agent delegation before returning the final answer.
