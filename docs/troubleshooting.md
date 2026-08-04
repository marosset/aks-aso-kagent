# Troubleshooting

## ASO pod exits on startup

Check the configured CRD pattern. ASO installs no CRDs by default and requires `crdPattern` for a fresh install.

```bash
kubectl logs -n azureserviceoperator-system deploy/azureserviceoperator-controller-manager -c manager
```

For ASO `v2.20.0`, the public Helm chart metadata currently reports chart version `2.19.0`. That chart can install the v2.20 operator image but may not include RBAC for the new Cognitive Services `Project` resource. This repo adds a supplemental `azureserviceoperator-cognitiveservices-projects-role` ClusterRole and binding from `infra/bootstrap/aso-rbac.tf`.

## Foundry resources do not become ready

Check ASO conditions and events.

```bash
kubectl get -n kagent-demo accounts.cognitiveservices.azure.com
kubectl describe -n kagent-demo account foundry-account
kubectl describe -n kagent-demo deployment gpt-4-1-nano
```

Common causes:

- The selected model is not available in the region.
- The subscription does not have enough quota.
- Role assignments have not propagated yet.
- ASO identity lacks permission at the demo resource group scope.
- Foundry `Project` creation requires managed identity. The repo templates set `identity.type: SystemAssigned` on both the Foundry account and project.
- ASO `v2.20.0` requires `properties.publicNetworkAccess` on the Foundry account. The repo template sets it to `Enabled` for the public demo path.

## Bootstrap fails on roleAssignments/write

The host machine identity may be able to create AKS, managed identities, and Foundry resources but not Azure RBAC role assignments. In that case `tofu apply` fails while creating `azurerm_role_assignment.aso_contributor`.

Use an account with RBAC management permissions to grant the generated ASO identity `Contributor` on the bootstrap resource group:

```bash
az role assignment create \
	--assignee-object-id <aso-principal-id> \
	--assignee-principal-type ServicePrincipal \
	--role Contributor \
	--scope /subscriptions/<subscription-id>/resourceGroups/<resource-group-name>
```

Then import the created assignment into OpenTofu state:

```bash
ARM_USE_MSI=true tofu -chdir=infra/bootstrap import \
	azurerm_role_assignment.aso_contributor \
	/subscriptions/<subscription-id>/resourceGroups/<resource-group-name>/providers/Microsoft.Authorization/roleAssignments/<assignment-id>
```

The ASO identity also needs `Role Based Access Control Administrator` on the same resource group so ASO can reconcile the example `authorization.azure.com/RoleAssignment` resource:

```bash
az role assignment create \
	--assignee-object-id <aso-principal-id> \
	--assignee-principal-type ServicePrincipal \
	--role "Role Based Access Control Administrator" \
	--scope /subscriptions/<subscription-id>/resourceGroups/<resource-group-name>
```

## Workload Identity token acquisition fails

With the implicit Foundry auth model (no `apiKeySecret`), the Go runtime authenticates with `DefaultAzureCredential`. If no credential resolves, the agent pod fails readiness at startup with an actionable credential error rather than failing silently on the first request. Check the runtime logs and the identity wiring:

```bash
kubectl logs -n kagent-demo deploy/aks-platform-advisor | grep -i -E 'foundry|credential|workload identity'
kubectl get pod -n kagent-demo -l app.kubernetes.io/name=aks-platform-advisor -o yaml | grep azure.workload.identity/use
kubectl get sa -n kagent-demo aks-platform-advisor -o yaml
kubectl get pod -n kagent-demo -l app.kubernetes.io/name=aks-triage-specialist -o yaml | grep azure.workload.identity/use
kubectl get sa -n kagent-demo aks-triage-specialist -o yaml
```

The pod label `azure.workload.identity/use: "true"` and the ServiceAccount annotation `azure.workload.identity/client-id` come from each agent's `deployment` fields. The client ID is filled in by `scripts/render-kagent-values.sh` (run automatically by `make apply-kagent`) from the ASO-generated `kagent-foundry-identity` ConfigMap. The committed manifests ship the client-id as an unresolved YAML alias, so `kubectl apply -k` and `kubectl kustomize` fail with `MalformedYAMLError: yaml: unknown anchor 'CLIENT_ID_UNSET_...' referenced` until the value is rendered. If you hit that error, run `make render-kagent-values` after the ASO identity has reconciled.

Also verify the identity's federated credential subject matches the agent ServiceAccount (`system:serviceaccount:kagent-demo:<agent>`) and that it has the `Cognitive Services User` (or `Cognitive Services OpenAI User`) role on the Foundry account. Federated identity credentials and Azure RBAC role assignments may take several minutes to propagate.

## Agent status: the Foundry model provider requires declarative runtime "go"

The Foundry provider is implemented only in the Go ADK. If an agent (or its summarizer/memory model) references a Foundry `ModelConfig` but is not on the Go runtime, the controller rejects it. Set `spec.declarative.runtime: go` on the agent.

## kagent CRDs are missing

The kagent examples require the Foundry provider branch. Install kagent before running `make apply-kagent`.

```bash
kubectl api-resources | grep kagent.dev
```

## kagent pods cannot pull from a private ACR

Attach the ACR to the AKS cluster so the kubelet identity gets `AcrPull`:

```bash
az aks update \
	--resource-group <resource-group-name> \
	--name <aks-name> \
	--attach-acr <acr-name-or-resource-id>
```
