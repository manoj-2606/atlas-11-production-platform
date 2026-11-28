# Atlas-11: Cost Breakdown

## Estimated Azure Spend (Dev Environment)

| Resource | SKU | Unit Cost | Daily Cost | Notes |
|----------|-----|-----------|------------|-------|
| AKS Control Plane | Free | $0.00 | $0.00 | Free for dev/test |
| 2× Standard_B2s | 2vCPU, 4GB | $0.042/hr × 2 | $2.02 | Burst-capable, cost-effective |
| ACR Basic | 10GB | — | $0.167 | Sufficient for single-region |
| Key Vault Standard | Per op | — | ~$0.03 | Minimal operations in dev |
| VNet / NSG | — | $0.00 | $0.00 | Free for basic networking |
| Load Balancer | Standard | $0.025/hr | $0.60 | Required by NGINX Ingress |
| **Total (24hr)** | | | **~$2.82** | |
| **Total (3-4hr session)** | | | **~₹80** | Actual project execution |

## Kubecost Attribution (by namespace)

| Namespace | Components | Est. Daily Cost |
|-----------|-----------|-----------------|
| atlas | App pod(s) | ~$0.15 |
| monitoring | Prometheus + Grafana + AlertManager | ~$0.80 |
| argocd | ArgoCD server + repo server + redis | ~$0.40 |
| kubecost | Cost analyzer | ~$0.20 |
| kyverno | Admission controller | ~$0.15 |
| ingress-nginx | NGINX controller | ~$0.10 |
| csi-secrets | CSI driver + Azure provider | ~$0.05 |

## Right-Sizing Justification

| Decision | Why | Alternative | Cost Difference |
|----------|-----|-------------|-----------------|
| B2s over D4s | Dev/demo only, burst-capable | D4s_v3 | 10× cheaper |
| 2 nodes over 3 | Full stack fits in ~3GB | 3 nodes | 33% savings |
| Basic ACR | No geo-rep needed | Standard ACR | 4× cheaper |
| Standard KV | No HSM for dev | Premium KV | 5× cheaper |
| 30GB OS disk | Minimal footprint | 128GB default | 4× cheaper |