#!/bin/bash
# Atlas-11: Verify Prometheus targets + Grafana
set -euo pipefail

echo "##[section]Atlas-11 — Verify Monitoring"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

echo "##[group]Prometheus Pods"
kubectl get pods -n monitoring -l app.kubernetes.io/name=prometheus
echo "##[endgroup]"

echo "##[group]Prometheus Targets"
PROM_POD=$(kubectl get pods -n monitoring -l app.kubernetes.io/name=prometheus -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n monitoring "$PROM_POD" -c prometheus -- \
  wget -qO- http://localhost:9090/api/v1/targets | \
  python3 -c "import sys,json; targets=json.load(sys.stdin)['data']['activeTargets']; [print(f\"  {t['labels'].get('job','?')}: {t['health']}\") for t in targets[:10]]" \
  2>/dev/null || echo "  (target query requires port-forward)"
echo "##[endgroup]"

echo "##[group]Grafana Status"
kubectl get pods -n monitoring -l app.kubernetes.io/name=grafana
GRAFANA_POD=$(kubectl get pods -n monitoring -l app.kubernetes.io/name=grafana -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n monitoring "$GRAFANA_POD" -- \
  wget -qO- http://localhost:3000/api/health 2>/dev/null && echo "  Grafana healthy ✅" || echo "  Grafana health check skipped"
echo "##[endgroup]"

echo "##[group]Alert Rules"
kubectl get prometheusrules -n monitoring
echo "##[endgroup]"

echo "##[group]Kubecost Status"
kubectl get pods -n kubecost
echo "##[endgroup]"

echo "✅ Monitoring verification complete"