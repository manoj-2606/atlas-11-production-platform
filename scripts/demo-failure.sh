#!/bin/bash
# Atlas-11: Demo — trigger CrashLoopBackOff + AlertManager
set -euo pipefail

echo "##[section]Atlas-11 — Demo: Failure Scenario"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

SVC_IP=$(kubectl get svc atlas-platform-app -n atlas -o jsonpath='{.spec.clusterIP}')

echo "Step 1: Triggering failure via /simulate/failure..."
kubectl run trigger-fail --rm -i --restart=Never --image=curlimages/curl -- \
  curl -sf -X POST "http://${SVC_IP}/simulate/failure" || true

echo "Step 2: Waiting 60 seconds for CrashLoopBackOff..."
sleep 60

echo "Step 3: Pod status (expect CrashLoopBackOff):"
kubectl get pods -n atlas

echo "Step 4: AlertManager should fire PodRestarts alert within 2-5 minutes"
echo "  Check AlertManager UI via port-forward:"
echo "  kubectl port-forward svc/prometheus-kube-prometheus-alertmanager -n monitoring 9093:9093"

echo "Step 5: Fixing — rollout restart"
kubectl rollout restart deployment atlas-platform-app -n atlas
kubectl rollout status deployment atlas-platform-app -n atlas --timeout=120s

echo "Step 6: Recovered pod status:"
kubectl get pods -n atlas

echo "✅ Failure demo complete — AlertManager should have fired"