# Architecture Diagram Generation Prompt

Use this prompt with draw.io, Excalidraw, or any diagramming tool to create the Atlas-11 master architecture diagram.

## Diagram Specification

**Title**: Atlas-11: Production-Grade Platform — Architecture

### Components to Include

| Component | Color | Shape |
|-----------|-------|-------|
| Azure DevOps (Pipeline) | Purple (#7B68EE) | Rounded rectangle |
| Terraform | Purple (#7B68EE) | Rounded rectangle |
| AKS Cluster boundary | Light blue (#E3F2FD) | Large rounded rectangle |
| ACR | Coral (#FF7F7F) | Rounded rectangle |
| Key Vault | Blue (#4FC3F7) | Rounded rectangle |
| VNet / Subnet | Light gray (#F5F5F5) | Dashed boundary |
| ArgoCD | Orange (#FFB74D) | Rounded rectangle |
| Prometheus | Red (#EF5350) | Rounded rectangle |
| Grafana | Orange (#FF9800) | Rounded rectangle |
| AlertManager | Yellow (#FFF176) | Rounded rectangle |
| Kubecost | Green (#81C784) | Rounded rectangle |
| Kyverno | Teal (#4DB6AC) | Rounded rectangle |
| CSI Driver | Blue (#42A5F5) | Rounded rectangle |
| NGINX Ingress | Green (#66BB6A) | Rounded rectangle |
| NetworkPolicy | Orange border | Dashed boundary |
| Managed Identity | Purple (#9575CD) | Small rectangle |
| Azure AD | Dark blue (#1565C0) | Cloud shape |
| App Pod | Green (#4CAF50) | Rounded rectangle |

### Arrow Colors

| Flow Type | Color | Style |
|-----------|-------|-------|
| Deployment flow | Green (#4CAF50) | Solid arrow |
| Monitoring flow | Blue (#2196F3) | Dashed arrow |
| Security flow | Orange (#FF9800) | Dotted arrow |
| Network flow | Purple (#9C27B0) | Solid arrow |

### Layout

```
[Azure DevOps] ──(OIDC)──> [Azure AD]
       │
       ├──(terraform)──> [AKS Cluster (2× B2s)]
       │                     ├── [atlas ns] ── [App Pod]
       │                     ├── [argocd ns] ── [ArgoCD]
       │                     ├── [monitoring ns] ── [Prometheus] [Grafana] [AlertManager]
       │                     ├── [kubecost ns] ── [Kubecost]
       │                     ├── [kyverno ns] ── [Kyverno]
       │                     ├── [ingress-nginx ns] ── [NGINX Ingress]
       │                     └── [csi-secrets ns] ── [CSI Driver]
       │
       ├──(docker push)──> [ACR]
       └──(secrets)──> [Key Vault]

[Managed Identity] ──(Workload Identity)──> [Key Vault]
[ArgoCD] ──(sync)──> [App Pod]
[Prometheus] ──(scrape)──> [App Pod]
[CSI Driver] ──(mount)──> [App Pod]
[NGINX Ingress] ──(route)──> [App Pod]
[Kyverno] ──(admit/reject)──> [App Pod]
```

This should be a wall-worthy diagram suitable for portfolio presentation.