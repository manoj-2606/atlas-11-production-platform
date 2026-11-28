# Atlas-11: Security Posture

## Layer-by-Layer Security

| Layer | Tool | What It Does |
|-------|------|-------------|
| **Source** | gitleaks (pre-commit) | Prevents secrets from reaching Git |
| **Build** | Trivy | Scans container images for CRITICAL/HIGH CVEs |
| **Build** | SBOM (spdx-json) | Software Bill of Materials for supply chain visibility |
| **Container** | Multi-stage Dockerfile | Non-root user, read-only rootfs, minimal base |
| **Registry** | ACR (admin disabled) | No shared credentials for image pulls |
| **Deploy** | OIDC / Workload Identity | Zero stored credentials in pipelines or pods |
| **Admission** | Kyverno | 5 ClusterPolicies: no-latest, require-limits, require-labels, no-privileged, no-default-SA-token |
| **Runtime** | NetworkPolicy (Calico) | deny-all default + selective allows for DNS, ingress, monitoring |
| **Secrets** | Key Vault + CSI Driver | Volume-mounted secrets with 30s rotation, never env vars |
| **Observability** | Prometheus alerts | Anomaly detection: error rates, latency, pod restarts |

## Zero Trust Approach

1. **Identity**: Every component authenticates via Workload Identity — pods to Key Vault, pipeline to Azure
2. **Network**: Default deny. Only explicitly allowed paths exist
3. **Admission**: No pod deploys without required labels, resource limits, and a pinned image tag
4. **Secrets**: Never in environment variables. Volume-mounted, rotated, backed by Azure Key Vault
5. **Supply Chain**: Every image scanned, every dependency in an SBOM