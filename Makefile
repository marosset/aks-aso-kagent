TF_CMD ?= tofu
BOOTSTRAP_DIR ?= infra/bootstrap
ASO_KUSTOMIZE_DIR ?= infra/kustomize/aso-foundry
KAGENT_KUSTOMIZE_DIR ?= infra/kustomize/kagent-agents

.PHONY: help fmt init validate plan apply destroy kubeconfig render-aso-values render-kagent-values apply-aso apply-kagent invoke-agent dashboard status clean

help:
	@printf '%s\n' 'Targets:'
	@printf '%s\n' '  fmt          Format OpenTofu/Terraform files'
	@printf '%s\n' '  init         Initialize bootstrap providers'
	@printf '%s\n' '  validate     Validate bootstrap configuration'
	@printf '%s\n' '  plan         Plan bootstrap infrastructure'
	@printf '%s\n' '  apply        Apply bootstrap infrastructure'
	@printf '%s\n' '  kubeconfig   Fetch AKS credentials from bootstrap outputs'
	@printf '%s\n' '  render-aso-values Fill ASO Kustomize settings from bootstrap outputs'
	@printf '%s\n' '  render-kagent-values Fill agent workload identity client-id from ASO ConfigMap'
	@printf '%s\n' '  apply-aso    Apply ASO-managed Foundry resources'
	@printf '%s\n' '  apply-kagent Apply kagent model, MCP server, and agent examples'
	@printf '%s\n' '  invoke-agent Invoke the Workload Identity demo agent through A2A'
	@printf '%s\n' '  dashboard    Port-forward and open the kagent dashboard'
	@printf '%s\n' '  status       Show useful Kubernetes status'
	@printf '%s\n' '  destroy      Destroy bootstrap infrastructure'

fmt:
	$(TF_CMD) -chdir=$(BOOTSTRAP_DIR) fmt -recursive

init:
	$(TF_CMD) -chdir=$(BOOTSTRAP_DIR) init

validate:
	$(TF_CMD) -chdir=$(BOOTSTRAP_DIR) validate

plan:
	$(TF_CMD) -chdir=$(BOOTSTRAP_DIR) plan

apply:
	$(TF_CMD) -chdir=$(BOOTSTRAP_DIR) apply

destroy:
	$(TF_CMD) -chdir=$(BOOTSTRAP_DIR) destroy

kubeconfig:
	./scripts/get-aks-credentials.sh

render-aso-values:
	./scripts/render-aso-values.sh

render-kagent-values:
	./scripts/render-kagent-values.sh

apply-aso: render-aso-values
	kubectl apply -k $(ASO_KUSTOMIZE_DIR)

apply-kagent: render-kagent-values
	kubectl apply -k $(KAGENT_KUSTOMIZE_DIR)

invoke-agent:
	./scripts/invoke-agent.sh

dashboard:
	./scripts/open-kagent-dashboard.sh

status:
	./scripts/wait-for-aso.sh --status-only
	./scripts/wait-for-foundry.sh --status-only

clean:
	rm -rf $(BOOTSTRAP_DIR)/.terraform
