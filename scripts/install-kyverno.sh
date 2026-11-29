#!/bin/bash
# Atlas-11: Install Kyverno admission controller
set -euo pipefail

echo "##[section]Atlas-11 — Install Kyverno"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace kyverno --dry-run=client -o yaml | kubectl apply -f -

helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update

helm upgrade --install kyverno kyverno/kyverno \
  --namespace kyverno \
  --version 3.2.7 \
  --set replicaCount=1 \
  --set resources.limits.cpu=500m \
  --set resources.limits.memory=512Mi \
  --set resources.requests.cpu=100m \
  --set resources.requests.memory=128Mi \
  --wait \
  --timeout 5m

echo "Waiting for Kyverno to be ready..."
kubectl wait --for=condition=available deployment/kyverno-admission-controller \
  -n kyverno --timeout=300s

echo "✅ Kyverno installed successfully"