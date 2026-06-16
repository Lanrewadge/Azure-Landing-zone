# Azure Landing Zone — Terraform helper commands
# Usage: make <target> ENV=prod|nonprod|dev
#
# Prerequisites:
#   - Terraform >= 1.9 installed
#   - Azure CLI authenticated: az login
#   - ENV variable set: make plan ENV=nonprod

ENV ?= nonprod
TFVARS = environments/$(ENV)/terraform.tfvars

.PHONY: help bootstrap fmt validate init plan apply destroy clean

help:
	@echo ""
	@echo "Azure Landing Zone — Terraform commands"
	@echo "========================================"
	@echo "  make bootstrap           Run bootstrap (once only — creates state storage + SP)"
	@echo "  make fmt                 Format all .tf files"
	@echo "  make validate            Validate Terraform configuration"
	@echo "  make init     ENV=<env>  Initialise Terraform for the given environment"
	@echo "  make plan     ENV=<env>  Show what Terraform will change"
	@echo "  make apply    ENV=<env>  Apply changes (prompts for confirmation)"
	@echo "  make destroy  ENV=<env>  Destroy all resources (USE WITH EXTREME CARE)"
	@echo "  make clean               Remove local .terraform and plan files"
	@echo ""
	@echo "Environments: prod | nonprod | dev"
	@echo ""

bootstrap:
	@echo "Running bootstrap..."
	cd bootstrap && terraform init && terraform apply

fmt:
	terraform fmt -recursive .

validate: fmt
	terraform init -backend=false
	terraform validate

init:
	@echo "Initialising for environment: $(ENV)"
	terraform init \
		-backend-config="key=platform/$(ENV)/alz.tfstate" \
		-reconfigure

plan: init
	@echo "Planning for environment: $(ENV)"
	terraform plan \
		-var-file="$(TFVARS)" \
		-out="$(ENV).tfplan"

apply: init
	@echo "Applying for environment: $(ENV)"
	terraform apply \
		-var-file="$(TFVARS)"

apply-auto: init
	@echo "Auto-applying for environment: $(ENV) (no confirmation)"
	terraform apply \
		-var-file="$(TFVARS)" \
		-auto-approve

destroy:
	@echo "DANGER: Destroying environment: $(ENV)"
	@read -p "Type the environment name to confirm: " confirm && [ "$$confirm" = "$(ENV)" ]
	terraform destroy \
		-var-file="$(TFVARS)"

clean:
	find . -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true
	find . -name "*.tfplan" -delete 2>/dev/null || true
	find . -name ".terraform.lock.hcl" -not -path "./.terraform.lock.hcl" -delete 2>/dev/null || true
	@echo "Cleaned."
