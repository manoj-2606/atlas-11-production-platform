# Atlas-11: Screenshots Guide

Capture these screenshots after a successful pipeline run for the README and portfolio.

| # | Filename | What to Capture | Where/When |
|---|----------|----------------|------------|
| 1 | `pipeline-overview.png` | ADO pipeline showing all 7 phases | ADO → Pipelines → Runs |
| 2 | `pipeline-phase3-parallel.png` | 5 parallel platform install stages | ADO → Pipeline run detail |
| 3 | `aks-nodes.png` | `kubectl get nodes -o wide` showing 2 B2s nodes | Terminal after deploy |
| 4 | `all-namespaces.png` | `kubectl get pods --all-namespaces` showing full stack | Terminal after deploy |
| 5 | `argocd-dashboard.png` | ArgoCD UI showing app synced | `kubectl port-forward svc/argocd-server -n argocd 8080:443` |
| 6 | `argocd-sync-detail.png` | ArgoCD app detail showing Helm resources | ArgoCD UI → app detail |
| 7 | `grafana-dashboard.png` | Custom atlas-app dashboard with metrics | `kubectl port-forward svc/prometheus-grafana -n monitoring 3000:80` |
| 8 | `prometheus-targets.png` | Prometheus targets page showing app scraped | `kubectl port-forward svc/prometheus-kube-prometheus-prometheus -n monitoring 9090:9090` |
| 9 | `alertmanager-alerts.png` | AlertManager showing configured alerts | `kubectl port-forward svc/prometheus-kube-prometheus-alertmanager -n monitoring 9093:9093` |
| 10 | `kubecost-namespace.png` | Kubecost cost per namespace | `kubectl port-forward svc/kubecost-cost-analyzer -n kubecost 9090:9090` |
| 11 | `kyverno-policies.png` | `kubectl get clusterpolicies` listing | Terminal |
| 12 | `kyverno-blocked.png` | Non-compliant deploy blocked | Terminal (verify-policies.sh output) |
| 13 | `keyvault-secrets.png` | Azure Portal → Key Vault → Secrets | Azure Portal |
| 14 | `secret-mounted.png` | `kubectl exec` showing mounted secret file | Terminal |
| 15 | `network-policies.png` | `kubectl get networkpolicies -n atlas` | Terminal |
| 16 | `ingress-working.png` | Browser showing app via Ingress external IP | Browser |
| 17 | `connectivity-matrix.png` | Pass/fail connectivity test results | Terminal (verify-networking.sh) |
| 18 | `demo-crashloop.png` | Pod in CrashLoopBackOff + AlertManager | Terminal + AlertManager UI |
| 19 | `demo-hpa-scaling.png` | HPA scaling pods under load | Terminal (kubectl get hpa) |
| 20 | `azure-resources.png` | Azure Portal showing all resources with tags | Azure Portal → Resource Group |