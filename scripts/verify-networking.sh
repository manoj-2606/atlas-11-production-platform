#!/bin/bash
# Atlas-11: Verify NetworkPolicies — connectivity matrix
set -euo pipefail

echo "##[section]Atlas-11 — Verify Networking"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

echo "##[group]NetworkPolicies"
kubectl get networkpolicies -n atlas
echo "##[endgroup]"

SVC_IP=$(kubectl get svc atlas-platform-app -n atlas -o jsonpath='{.spec.clusterIP}')

echo "##[group]Connectivity Matrix"
echo "Testing from different namespaces..."

# From ingress-nginx → app (should PASS)
kubectl run test-ingress --rm -i --restart=Never --namespace=ingress-nginx --image=curlimages/curl -- \
  curl -sf --max-time 5 "http://${SVC_IP}:80/health" 2>/dev/null \
  && echo "  ingress-nginx → atlas: ✅ PASS" \
  || echo "  ingress-nginx → atlas: ❌ BLOCKED (or timeout)"

# From monitoring → app (should PASS for scrape)
kubectl run test-monitoring --rm -i --restart=Never --namespace=monitoring --image=curlimages/curl -- \
  curl -sf --max-time 5 "http://${SVC_IP}:80/metrics" 2>/dev/null \
  && echo "  monitoring → atlas: ✅ PASS" \
  || echo "  monitoring → atlas: ❌ BLOCKED (or timeout)"

# From default → app (should FAIL — deny-all)
kubectl run test-default --rm -i --restart=Never --namespace=default --image=curlimages/curl -- \
  curl -sf --max-time 5 "http://${SVC_IP}:80/health" 2>/dev/null \
  && echo "  default → atlas: ❌ SHOULD BE BLOCKED" \
  || echo "  default → atlas: ✅ Correctly BLOCKED"

echo "##[endgroup]"

echo "##[group]Ingress Controller"
kubectl get svc -n ingress-nginx
INGRESS_IP=$(kubectl get svc ingress-nginx-controller -n ingress-nginx \
  -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
if [ -n "$INGRESS_IP" ]; then
  echo "External IP: $INGRESS_IP"
  curl -sf --max-time 5 "http://${INGRESS_IP}/health" && echo "  External → app: ✅" || echo "  External → app: pending Ingress config"
fi
echo "##[endgroup]"

echo "✅ Networking verification complete"