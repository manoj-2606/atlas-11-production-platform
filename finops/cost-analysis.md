# Atlas-11: Cost Analysis Template

## Dev Environment (Actual) — Per Day

| Resource | SKU | Cost/hr | Cost/Day |
|----------|-----|---------|----------|
| AKS Control Plane | Free tier | $0.00 | $0.00 |
| 2× Standard_B2s Nodes | 2 vCPU, 4GB RAM each | $0.042 × 2 | $2.02 |
| ACR Basic | 10GB storage | — | $0.167 |
| Key Vault Standard | Per operation | — | ~$0.03 |
| VNet / NSG | Free | $0.00 | $0.00 |
| Load Balancer (Ingress) | Standard | $0.025/hr | $0.60 |
| **Total** | | | **~$2.82/day (~₹235)** |

> **Actual observed**: ~₹80 per project day (resources up for ~3-4 hours only)

## Production Comparison (Hypothetical)

| Resource | SKU | Cost/Day |
|----------|-----|----------|
| AKS Control Plane | Standard tier | $2.40 |
| 3× Standard_D4s_v3 | 4 vCPU, 16GB each | $14.40 |
| ACR Standard | Geo-replication | $0.67 |
| Key Vault Premium | HSM-backed | $1.00 |
| Load Balancer + WAF | Standard + AppGW | $6.00 |
| **Total** | | **~$24.47/day** |

## Right-Sizing Justification

| Choice | Why |
|--------|-----|
| B2s over D4s | Dev/demo — 2 vCPU + 4GB sufficient for platform stack |
| 2 nodes over 1 | Full platform stack (ArgoCD + Prometheus + Grafana + Kyverno + CSI + Ingress + app) needs ~3GB RAM |
| Basic ACR | No geo-replication needed for single-region dev |
| Standard KV | Premium HSM not required for dev secrets |
| 30GB OS disk | Minimal — default is 128GB which is wasteful |