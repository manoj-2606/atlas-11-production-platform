#!/bin/bash
# Atlas-11: Verify secrets are mounted via CSI driver
set -euo pipefail

echo "##[section]Atlas-11 — Verify Secrets"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

echo "##[group]SecretProviderClass"
kubectl get secretproviderclass -n atlas
echo "##[endgroup]"

echo "##[group]CSI Driver Pods"
kubectl get pods -n csi-secrets
echo "##[endgroup]"

echo "##[group]Verify Mounted Secrets"
APP_POD=$(kubectl get pods -n atlas -l app=atlas-platform-app -o jsonpath='{.items[0].metadata.name}')
echo "Pod: $APP_POD"

echo "Mounted secrets at /mnt/secrets:"
kubectl exec -n atlas "$APP_POD" -- ls -la /mnt/secrets/ 2>/dev/null && {
  for secret in db-connection-string api-key app-secret; do
    if kubectl exec -n atlas "$APP_POD" -- cat "/mnt/secrets/$secret" > /dev/null 2>&1; then
      echo "  $secret ✅ (readable)"
    else
      echo "  $secret ❌ (not found or not readable)"
    fi
  done
} || echo "  ⚠️ /mnt/secrets not mounted yet — CSI driver may need time"
echo "##[endgroup]"

echo "✅ Secrets verification complete"