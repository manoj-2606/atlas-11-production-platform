#!/bin/bash
# Atlas-11: Apply all Kyverno ClusterPolicies
set -euo pipefail

echo "##[section]Atlas-11 — Apply Kyverno Policies"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

SELF_DIR="$BUILD_SOURCESDIRECTORY"

echo "Applying 5 Kyverno ValidatingPolicies..."

for policy in disallow-latest-tag require-resource-limits require-labels disallow-privileged disallow-default-sa-token; do
  echo "  Applying: ${policy}"
  kubectl apply -f "$SELF_DIR/platform/policies/kyverno/${policy}.yaml"
done

echo ""
echo "##[group]Active Policies"
kubectl get validatingpolicies.policies.kyverno.io
echo "##[endgroup]"

echo "✅ All 5 Kyverno policies applied"