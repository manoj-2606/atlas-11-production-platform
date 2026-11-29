#!/bin/bash
# Atlas-11: Deploy app via Helm
set -euo pipefail

echo "##[section]Atlas-11 — Deploy Application"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"
ACR_LOGIN="$3"
IMAGE_TAG="$4"
KV_NAME="$5"
WI_CLIENT_ID="$6"
TENANT_ID="$7"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace atlas --dry-run=client -o yaml | kubectl apply -f -

SELF_DIR="$BUILD_SOURCESDIRECTORY"

# Remove standalone SPC so Helm can manage it
kubectl delete secretproviderclass atlas-platform-app-secrets -n atlas --ignore-not-found

helm upgrade --install atlas-platform "$SELF_DIR/charts/atlas-platform" \
  --namespace atlas \
  --values "$SELF_DIR/charts/atlas-platform/values.yaml" \
  --values "$SELF_DIR/charts/atlas-platform/values-dev.yaml" \
  --set image.repository="${ACR_LOGIN}/atlas-platform-app" \
  --set image.tag="${IMAGE_TAG}" \
  --set secrets.keyvaultName="${KV_NAME}" \
  --set secrets.clientId="${WI_CLIENT_ID}" \
  --set secrets.tenantId="${TENANT_ID}" \
  --set serviceAccount.annotations."azure\.workload\.identity/client-id"="${WI_CLIENT_ID}" \
  --wait \
  --timeout 5m \
  --set secrets.enabled=false

echo ""
echo "Deployment status:"
kubectl get pods -n atlas
kubectl get svc -n atlas

echo "✅ Application deployed via Helm"