#!/usr/bin/env bash
# Apply Terraform changes for a given environment.
# Usage: ./scripts/apply.sh <environment>

set -euo pipefail

ENV="${1:?Usage: $0 <environment>}"
PLAN_FILE="${ENV}.tfplan"
TFVARS="environments/${ENV}/terraform.tfvars"

if [[ -f "$PLAN_FILE" ]]; then
  echo "Applying saved plan: $PLAN_FILE"
  terraform apply "$PLAN_FILE"
else
  echo "No saved plan found. Applying with var-file (will prompt for confirmation)..."
  terraform apply -var-file="$TFVARS"
fi

echo ""
echo "Apply complete for environment: $ENV"
