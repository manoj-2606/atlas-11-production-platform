#!/bin/bash
# Atlas-11: Demo — trigger HPA scaling under load
set -euo pipefail

echo "##[section]Atlas-11 — Demo: HPA Scaling"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

SVC_IP=$(kubectl get svc atlas-platform-app -n atlas -o jsonpath='{.spec.clusterIP}')

echo "Step 1: Current HPA status:"
kubectl get hpa -n atlas

echo "Step 2: Triggering CPU load via /simulate/load..."
kubectl run trigger-load --rm -i --restart=Never --image=curlimages/curl -- \
  curl -sf -X POST "http://${SVC_IP}/simulate/load" || true

echo "Step 3: Waiting 60 seconds for HPA to react..."
sleep 60

echo "Step 4: HPA status (expect scaling):"
kubectl get hpa -n atlas

echo "Step 5: Pod count:"
kubectl get pods -n atlas

echo "Step 6: Waiting for scale-down (120 seconds)..."
sleep 120

echo "Step 7: Final HPA status:"
kubectl get hpa -n atlas

echo "✅ HPA scaling demo complete"