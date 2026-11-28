#!/bin/bash
# Atlas-11: Import Grafana dashboards via ConfigMap (sidecar auto-import)
set -euo pipefail

echo "##[section]Atlas-11 — Import Grafana Dashboards"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

SELF_DIR="$(Build.SourcesDirectory)/atlas-11-production-platform"

echo "Creating dashboard ConfigMaps with grafana_dashboard label..."

# App Dashboard
kubectl create configmap grafana-dashboard-atlas-app \
  --from-file=atlas-app-dashboard.json="$SELF_DIR/platform/monitoring/dashboards/atlas-app-dashboard.json" \
  --namespace monitoring \
  --dry-run=client -o yaml | \
  kubectl label --local -f - grafana_dashboard="1" -o yaml --dry-run=client | \
  kubectl apply -f -

# SLO Dashboard
kubectl create configmap grafana-dashboard-atlas-slo \
  --from-file=slo-dashboard.json="$SELF_DIR/platform/monitoring/dashboards/slo-dashboard.json" \
  --namespace monitoring \
  --dry-run=client -o yaml | \
  kubectl label --local -f - grafana_dashboard="1" -o yaml --dry-run=client | \
  kubectl apply -f -

echo ""
echo "Dashboard ConfigMaps:"
kubectl get configmaps -n monitoring -l grafana_dashboard=1

echo "✅ Grafana dashboards imported (auto-discovered by sidecar)"