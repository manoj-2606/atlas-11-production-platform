#!/bin/bash
# Atlas-11: Apply all NetworkPolicies
set -euo pipefail

echo "##[section]Atlas-11 — Apply Network Policies"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace atlas --dry-run=client -o yaml | kubectl apply -f -

SELF_DIR="$(Build.SourcesDirectory)/atlas-11-production-platform"

echo "Applying NetworkPolicies to atlas namespace..."

for np in deny-all allow-dns allow-ingress allow-monitoring allow-app-to-app; do
  echo "  Applying: ${np}"
  kubectl apply -f "$SELF_DIR/platform/network-policies/${np}.yaml"
done

echo ""
echo "Active NetworkPolicies:"
kubectl get networkpolicies -n atlas

echo "✅ All NetworkPolicies applied (deny-all + 4 selective allows)"