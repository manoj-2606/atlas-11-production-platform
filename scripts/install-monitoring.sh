#!/bin/bash
# Atlas-11: Install kube-prometheus-stack + Kubecost
set -euo pipefail

echo "##[section]Atlas-11 — Install Monitoring Stack"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace kubecost --dry-run=client -o yaml | kubectl apply -f -

SELF_DIR="$(Build.SourcesDirectory)/atlas-11-production-platform"

# Wait for nodes to be ready before installing heavy stack
echo "Waiting for all nodes to be Ready..."
kubectl wait --for=condition=Ready nodes --all --timeout=120s

echo "##[group]Install kube-prometheus-stack"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --values "$SELF_DIR/platform/monitoring/values-prometheus-stack.yaml" \
  --wait \
  --timeout 15m
echo "##[endgroup]"

echo "##[group]Install Kubecost"
helm repo add kubecost https://kubecost.github.io/cost-analyzer/
helm repo update

helm upgrade --install kubecost kubecost/cost-analyzer \
  --namespace kubecost \
  --values "$SELF_DIR/platform/monitoring/values-kubecost.yaml" \
  --wait \
  --timeout 10m
echo "##[endgroup]"

echo "✅ Monitoring stack installed (Prometheus + Grafana + AlertManager + Kubecost)"