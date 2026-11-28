#!/bin/bash
# Atlas-11: Install ArgoCD via Helm
set -euo pipefail

echo "##[section]Atlas-11 — Install ArgoCD"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

helm repo add argo https://argoproj.github.io/argo-helm
helm repo update

SELF_DIR="$(Build.SourcesDirectory)/atlas-11-production-platform"

helm upgrade --install argocd argo/argo-cd \
  --namespace argocd \
  --values "$SELF_DIR/platform/argocd/values-argocd.yaml" \
  --wait \
  --timeout 5m

echo "Waiting for ArgoCD server to be ready..."
kubectl wait --for=condition=available deployment/argocd-server \
  -n argocd --timeout=300s

ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d)
echo "##[warning]ArgoCD admin password: ${ARGOCD_PASSWORD} (rotate in production!)"

echo "✅ ArgoCD installed successfully"