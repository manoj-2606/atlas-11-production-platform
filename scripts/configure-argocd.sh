#!/bin/bash
# Atlas-11: Configure ArgoCD Application + AppProject
set -euo pipefail

echo "##[section]Atlas-11 — Configure ArgoCD"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

SELF_DIR="$(Build.SourcesDirectory)/atlas-11-production-platform"

echo "Applying ArgoCD AppProject..."
kubectl apply -f "$SELF_DIR/platform/argocd/appprojects/atlas-project.yaml"

echo "Applying ArgoCD Application..."
kubectl apply -f "$SELF_DIR/platform/argocd/applications/atlas-app.yaml"

echo ""
echo "ArgoCD Applications:"
kubectl get applications -n argocd

echo "✅ ArgoCD configured — app will auto-sync from Git"