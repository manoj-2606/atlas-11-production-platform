#!/bin/bash
# Atlas-11: Configure SecretProviderClass (standalone, for non-Helm deploys)
set -euo pipefail

echo "##[section]Atlas-11 — Configure Secrets"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"
KV_NAME="$3"
WI_CLIENT_ID="$4"
TENANT_ID="$5"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace atlas --dry-run=client -o yaml | kubectl apply -f -

SELF_DIR="$(Build.SourcesDirectory)/atlas-11-production-platform"

# Substitute values in SecretProviderClass template
sed \
  -e "s|\${WORKLOAD_IDENTITY_CLIENT_ID}|${WI_CLIENT_ID}|g" \
  -e "s|\${KEY_VAULT_NAME}|${KV_NAME}|g" \
  -e "s|\${TENANT_ID}|${TENANT_ID}|g" \
  "$SELF_DIR/platform/secrets/csi-driver/secret-provider-class.yaml" | kubectl apply -f -

echo "✅ SecretProviderClass configured for Key Vault: ${KV_NAME}"