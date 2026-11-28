#!/bin/bash
# Atlas-11: Verify app health + smoke test
set -euo pipefail

echo "##[section]Atlas-11 — Verify Application"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

echo "##[group]Pod Status"
kubectl get pods -n atlas -o wide
echo "##[endgroup]"

echo "##[group]Health Check"
SVC_IP=$(kubectl get svc atlas-platform-app -n atlas -o jsonpath='{.spec.clusterIP}')
echo "Service ClusterIP: ${SVC_IP}"

kubectl run health-check --rm -i --restart=Never --image=curlimages/curl -- \
  curl -sf "http://${SVC_IP}/health" && echo "  /health ✅" || echo "  /health ❌"
echo "##[endgroup]"

echo "##[group]Smoke Tests"
kubectl run smoke-info --rm -i --restart=Never --image=curlimages/curl -- \
  curl -sf "http://${SVC_IP}/info" && echo "  /info ✅" || echo "  /info ❌"

kubectl run smoke-metrics --rm -i --restart=Never --image=curlimages/curl -- \
  curl -sf "http://${SVC_IP}/metrics" | head -5 && echo "  /metrics ✅" || echo "  /metrics ❌"
echo "##[endgroup]"

echo "✅ Application verification complete"