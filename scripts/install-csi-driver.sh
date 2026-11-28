#!/bin/bash
# Atlas-11: Install CSI Secrets Store Driver + Azure Provider
set -euo pipefail

echo "##[section]Atlas-11 — Install CSI Secrets Store Driver"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace csi-secrets --dry-run=client -o yaml | kubectl apply -f -

echo "##[group]Install Secrets Store CSI Driver"
helm repo add secrets-store-csi-driver https://kubernetes-sigs.github.io/secrets-store-csi-driver/charts
helm repo update

helm upgrade --install csi-secrets-store secrets-store-csi-driver/secrets-store-csi-driver \
  --namespace csi-secrets \
  --set enableSecretRotation=true \
  --set rotationPollInterval=30s \
  --wait \
  --timeout 5m
echo "##[endgroup]"

echo "##[group]Install Azure Provider"
helm repo add csi-secrets-store-provider-azure https://azure.github.io/secrets-store-csi-driver-provider-azure/charts
helm repo update

helm upgrade --install csi-azure csi-secrets-store-provider-azure/csi-secrets-store-provider-azure \
  --namespace csi-secrets \
  --set "secrets-store-csi-driver.install=false" \
  --wait \
  --timeout 5m
echo "##[endgroup]"

echo "✅ CSI Secrets Store Driver + Azure Provider installed (rotation: 30s)"