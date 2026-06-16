#!/usr/bin/env bash
# Initialise Terraform for a given environment.
# Usage: ./scripts/init.sh <environment> [storage_account] [resource_group]
#
# Examples:
#   ./scripts/init.sh nonprod
#   ./scripts/init.sh prod mystorageaccount myrg

set -euo pipefail

ENV="${1:?Usage: $0 <environment> [storage_account] [resource_group]}"
STORAGE_ACCOUNT="${2:-}"
RESOURCE_GROUP="${3:-}"

echo "Initialising Terraform for environment: $ENV"

# If storage account details not provided, try to read from environment variables
STORAGE_ACCOUNT="${STORAGE_ACCOUNT:-${BACKEND_STORAGE_ACCOUNT:-}}"
RESOURCE_GROUP="${RESOURCE_GROUP:-${BACKEND_RESOURCE_GROUP:-}}"

if [[ -z "$STORAGE_ACCOUNT" || -z "$RESOURCE_GROUP" ]]; then
  echo "ERROR: Provide storage account and resource group as args, or set:"
  echo "  BACKEND_STORAGE_ACCOUNT and BACKEND_RESOURCE_GROUP environment variables"
  exit 1
fi

terraform init \
  -backend-config="resource_group_name=${RESOURCE_GROUP}" \
  -backend-config="storage_account_name=${STORAGE_ACCOUNT}" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=platform/${ENV}/alz.tfstate" \
  -reconfigure

echo "Terraform initialised for environment: $ENV"
