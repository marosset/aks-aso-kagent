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

Check that the agent pod has the Workload Identity label and that the service account has the client ID annotation.

```bash
kubectl get pod -n kagent-demo -l app.kubernetes.io/name=aks-platform-advisor -o yaml | grep azure.workload.identity/use
kubectl get sa -n kagent-demo aks-platform-advisor -o yaml
kubectl get pod -n kagent-demo -l app.kubernetes.io/name=aks-triage-specialist -o yaml | grep azure.workload.identity/use
kubectl get sa -n kagent-demo aks-triage-specialist -o yaml
```

Federated identity credentials and Azure RBAC role assignments may take several minutes to propagate.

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
