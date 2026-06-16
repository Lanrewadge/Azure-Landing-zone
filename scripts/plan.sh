#!/usr/bin/env bash
# Run terraform plan for a given environment.
# Usage: ./scripts/plan.sh <environment>

set -euo pipefail

ENV="${1:?Usage: $0 <environment>}"
TFVARS="environments/${ENV}/terraform.tfvars"

if [[ ! -f "$TFVARS" ]]; then
  echo "ERROR: $TFVARS not found. Copy terraform.tfvars.example to $TFVARS and fill in your values."
  exit 1
fi

echo "Planning environment: $ENV"

terraform plan \
  -var-file="$TFVARS" \
  -out="${ENV}.tfplan"

echo ""
echo "Plan saved to ${ENV}.tfplan"
echo "Review the plan above, then run: ./scripts/apply.sh $ENV"
