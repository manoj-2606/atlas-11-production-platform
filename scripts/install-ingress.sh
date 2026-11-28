#!/bin/bash
# Atlas-11: Install NGINX Ingress Controller
set -euo pipefail

echo "##[section]Atlas-11 — Install NGINX Ingress Controller"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace ingress-nginx --dry-run=client -o yaml | kubectl apply -f -

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --set controller.replicaCount=1 \
  --set controller.resources.limits.cpu=200m \
  --set controller.resources.limits.memory=256Mi \
  --set controller.resources.requests.cpu=100m \
  --set controller.resources.requests.memory=128Mi \
  --set controller.service.annotations."service\.beta\.kubernetes\.io/azure-load-balancer-health-probe-request-path"="/healthz" \
  --wait \
  --timeout 5m

echo "Waiting for external IP..."
for i in $(seq 1 30); do
  EXTERNAL_IP=$(kubectl get svc ingress-nginx-controller -n ingress-nginx \
    -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
  if [ -n "$EXTERNAL_IP" ]; then
    echo "✅ Ingress Controller external IP: $EXTERNAL_IP"
    echo "##vso[task.setvariable variable=INGRESS_IP;isOutput=true]${EXTERNAL_IP}"
    break
  fi
  echo "  Waiting for IP... ($i/30)"
  sleep 10
done

if [ -z "$EXTERNAL_IP" ]; then
  echo "##[warning]External IP not assigned yet — may need more time"
fi