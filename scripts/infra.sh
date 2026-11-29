#!/bin/bash
# Atlas-11: Infrastructure provisioning via Terraform
# Runs in AzureCLI@2 task with addSpnToEnvironment: true
set -euo pipefail

echo "##[section]Atlas-11 — Infrastructure Provisioning"
echo "##[group]Environment Setup"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
export ARM_OIDC_TOKEN=$idToken

TERRAFORM_VERSION="1.9.8"
TF_DIR="$BUILD_SOURCESDIRECTORY/terraform"

echo "Installing Terraform ${TERRAFORM_VERSION}..."
curl -sLo terraform.zip "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip"
unzip -o terraform.zip -d /usr/local/bin/
terraform --version
echo "##[endgroup]"

echo "##[group]Terraform Init"

# Purge soft-deleted secrets from previous runs
for secret in db-connection-string api-key app-secret; do
  az keyvault secret purge --vault-name "kv-atlas11-dev" --name "$secret" 2>/dev/null || true
done
cd "$TF_DIR"
terraform init \

# Purge soft-deleted secrets from previous runs
for secret in db-connection-string api-key app-secret; do
  az keyvault secret purge --vault-name "kv-atlas11-dev" --name "$secret" 2>/dev/null || true
done

cd "$TF_DIR"
terraform init \
  -backend-config="resource_group_name=rg-atlas-tfstate" \
  -backend-config="storage_account_name=atlastfstate2606" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=atlas-11.tfstate" \
  -backend-config="use_oidc=true"
echo "##[endgroup]"

echo "##[group]Terraform Plan"
terraform plan \
  -var-file=environments/dev.tfvars \
  -out=tfplan \
  -input=false
echo "##[endgroup]"

echo "##[group]Terraform Apply"
terraform apply -auto-approve -input=false tfplan
echo "##[endgroup]"

echo "##[section]Exporting Terraform Outputs"

RG_NAME=$(terraform output -raw resource_group_name)
AKS_NAME=$(terraform output -raw aks_cluster_name)
ACR_NAME=$(terraform output -raw acr_name)
ACR_LOGIN=$(terraform output -raw acr_login_server)
KV_NAME=$(terraform output -raw key_vault_name)
KV_URI=$(terraform output -raw key_vault_uri)
WI_CLIENT_ID=$(terraform output -raw workload_identity_client_id)
TENANT=$(terraform output -raw tenant_id)

echo "##vso[task.setvariable variable=RG_NAME;isOutput=true]${RG_NAME}"
echo "##vso[task.setvariable variable=AKS_NAME;isOutput=true]${AKS_NAME}"
echo "##vso[task.setvariable variable=ACR_NAME;isOutput=true]${ACR_NAME}"
echo "##vso[task.setvariable variable=ACR_LOGIN;isOutput=true]${ACR_LOGIN}"
echo "##vso[task.setvariable variable=KV_NAME;isOutput=true]${KV_NAME}"
echo "##vso[task.setvariable variable=KV_URI;isOutput=true]${KV_URI}"
echo "##vso[task.setvariable variable=WI_CLIENT_ID;isOutput=true]${WI_CLIENT_ID}"
echo "##vso[task.setvariable variable=TENANT_ID;isOutput=true]${TENANT}"

echo "✅ Infrastructure provisioned successfully"
echo "  Resource Group: ${RG_NAME}"
echo "  AKS Cluster: ${AKS_NAME}"
echo "  ACR: ${ACR_LOGIN}"
echo "  Key Vault: ${KV_NAME}"