#!/bin/bash
# Atlas-11: Destroy all infrastructure
set -euo pipefail

echo "##[section]Atlas-11 — Destroy Infrastructure"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)

TERRAFORM_VERSION="1.9.8"
TF_DIR="$(Build.SourcesDirectory)/atlas-11-production-platform/terraform"

echo "Installing Terraform ${TERRAFORM_VERSION}..."
curl -sLo terraform.zip "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
unzip -o terraform.zip -d /usr/local/bin/

cd "$TF_DIR"

terraform init \
  -backend-config="resource_group_name=rg-atlas-tfstate" \
  -backend-config="storage_account_name=atlastfstate2606" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=atlas-11.tfstate" \
  -backend-config="use_oidc=true"

echo "Destroying all resources..."
terraform destroy \
  -var-file=environments/dev.tfvars \
  -auto-approve \
  -input=false

echo "✅ All Atlas-11 infrastructure destroyed"