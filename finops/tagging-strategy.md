# Atlas-11: Tagging Strategy

## Why Tags Matter

1. **Cost Attribution**: Know exactly what each workload costs
2. **Chargeback**: Allocate costs to teams and projects
3. **Budget Alerts**: Set alerts per cost-center tag
4. **Compliance**: Track who created what and when to destroy it
5. **Automation**: Auto-cleanup based on `destroy-by` tag

## Tag Taxonomy

| Tag | Purpose | Example |
|-----|---------|---------|
| `project` | Which project owns this resource | atlas-11-production-platform |
| `environment` | Dev / staging / prod | dev |
| `team` | Owning team | platform |
| `cost-center` | Budget allocation unit | atlas-learning |
| `created-by` | How it was created | terraform |
| `managed-by` | How it is managed | azure-devops |
| `destroy-by` | When to tear down | end-of-day |

## Enforcement Layers

### Infrastructure (Terraform)
```hcl
locals {
  default_tags = {
    project      = "atlas-11-production-platform"
    environment  = var.environment
    # ... all 7 tags
  }
}
```
Every `azurerm_*` resource inherits `local.default_tags`.

### Kubernetes (Kyverno)
`require-labels` ClusterPolicy blocks any Pod missing `cost-center` label.
This catches human `kubectl apply` that bypasses Terraform.

### Visibility (Kubecost)
Kubecost attributes cost per namespace and per deployment.
Query: "How much does the monitoring stack cost vs. the app?"

## Querying Costs by Tag

```bash
# Azure CLI — cost by project tag
az cost management query \
  --type Usage \
  --timeframe MonthToDate \
  --dataset-filter "{\"tags\":{\"name\":\"project\",\"values\":[\"atlas-11-production-platform\"]}}"
```