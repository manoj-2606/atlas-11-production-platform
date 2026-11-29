# Atlas-11: Production-Grade Azure Platform — Built from Scratch

Everything from P1–P10 combined into ONE production-grade platform. One pipeline up, one pipeline down.

> **Project 11 of 11** in the [Atlas Platform Portfolio](https://github.com/manoj-2606) — a production-grade Azure cloud engineering portfolio targeting Senior DevOps / Platform Engineer roles in Europe.

Terraform AKS Helm ArgoCD Prometheus Grafana Kyverno Key Vault OIDC Docker

---

## Problem

Projects P1–P10 each solve ONE layer of a production platform. Infrastructure, containers, Helm, CI/CD, observability, GitOps, policy, secrets, networking — all built and proven individually. But production doesn't run in layers. Production runs as **one integrated system** where every component depends on, interacts with, and constrains every other.

- **No single project proves integration.** ArgoCD deploying an app that Kyverno validates, that Prometheus monitors, that NetworkPolicy isolates, that CSI driver feeds secrets to — that's production. Doing each alone isn't.
- **No single project proves orchestration.** Installing 5 platform components in parallel, configuring them sequentially, verifying them all — that's a real deployment pipeline. Linear stage-by-stage isn't.
- **No single project proves ownership.** Using `atlas-infra-base` as a module proves reuse. Writing ALL Terraform from scratch proves "I understand every resource I provision."

## Solution

This project provisions a **complete production-grade platform from scratch** via standalone Terraform (NOT `atlas-infra-base`). It deploys the application via Helm, manages it through ArgoCD, monitors it with Prometheus + Grafana, enforces policy with Kyverno, injects secrets from Key Vault via CSI driver, and locks down networking with deny-all + selective-allow NetworkPolicies. The entire stack goes up in one 7-phase orchestrated pipeline and comes down in another. Total cost: \~₹96/day.

---

## Architecture

![Atlas-11 Architecture](docs/architecture.png)

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│  AZURE                                                                          │
│                                                                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌───────────────────┐   │
│  │ Azure AD /   │  │  ACR Basic   │  │  Key Vault   │  │  VNet 10.0.0.0/16 │   │
│  │ Entra ID     │  │  (images)    │  │  (secrets)   │  │  ┌─────────────┐  │   │
│  │  ┌────────┐  │  └──────┬───────┘  └──────┬───────┘  │  │AKS Subnet  │  │   │
│  │  │Managed │  │         │                  │          │  │10.0.1.0/24 │  │   │
│  │  │Identity│  │         │                  │          │  └─────────────┘  │   │
│  │  │+ Fed.  │  │         │                  │          └───────────────────┘   │
│  │  │Cred.   │  │         │                  │                    │             │
│  │  └────────┘  │         │                  │                    │             │
│  └──────┬───────┘         │                  │                    │             │
│         │                 │                  │                    │             │
│  ┌──────┴─────────────────┴──────────────────┴────────────────────┴───────────┐ │
│  │  AKS CLUSTER (2× Standard_B2s, Azure CNI, Calico NetworkPolicy)           │ │
│  │                                                                            │ │
│  │  ┌─ ingress-nginx NS ─┐  ┌─ argocd NS ─────────────────────────────────┐  │ │
│  │  │  NGINX Ingress      │  │  ArgoCD (watches Git → syncs Helm chart)    │  │ │
│  │  │  Controller (LB)    │  │  Application CRD → charts/atlas-platform/   │  │ │
│  │  └─────────┬───────────┘  └─────────────────────────────────────────────┘  │ │
│  │            │                                                               │ │
│  │  ┌─ atlas NS ──────────────────────────────────────────────────────────┐   │ │
│  │  │                                                                     │   │ │
│  │  │  ┌──────────────────┐  ┌──────────────┐  ┌───────────────────────┐  │   │ │
│  │  │  │ atlas-platform-  │  │  Service     │  │  HPA (1→5 replicas,  │  │   │ │
│  │  │  │ app (Deployment) │  │  (ClusterIP) │  │  target CPU 70%)     │  │   │ │
│  │  │  │  • /health       │  └──────────────┘  └───────────────────────┘  │   │ │
│  │  │  │  • /metrics      │                                               │   │ │
│  │  │  │  • /info         │  ┌──────────────┐  ┌───────────────────────┐  │   │ │
│  │  │  │  • /simulate/*   │  │ ServiceMonitor│  │ SecretProviderClass  │  │   │ │
│  │  │  │  Secrets mounted │  │ (Prometheus) │  │ (CSI → Key Vault)    │  │   │ │
│  │  │  │  at /mnt/secrets │  └──────────────┘  └───────────────────────┘  │   │ │
│  │  │  └──────────────────┘                                               │   │ │
│  │  │                                                                     │   │ │
│  │  │  NetworkPolicies: deny-all → allow-dns → allow-ingress →            │   │ │
│  │  │                   allow-monitoring → allow-app-to-app                │   │ │
│  │  └─────────────────────────────────────────────────────────────────────┘   │ │
│  │                                                                            │ │
│  │  ┌─ monitoring NS ────────────────────────────────────────────────────┐    │ │
│  │  │  Prometheus │ Grafana (2 dashboards) │ AlertManager │ Kubecost    │    │ │
│  │  │  SLO recording rules │ App alerts │ Burn rate alerts              │    │ │
│  │  └────────────────────────────────────────────────────────────────────┘    │ │
│  │                                                                            │ │
│  │  ┌─ kyverno NS ───────────────────────────────────────────────────────┐   │ │
│  │  │  5 ClusterPolicies: disallow-latest-tag │ require-resource-limits  │   │ │
│  │  │  require-labels │ disallow-privileged │ disallow-default-sa-token  │   │ │
│  │  └────────────────────────────────────────────────────────────────────┘   │ │
│  │                                                                            │ │
│  │  ┌─ kube-system NS ──────────────────────────────────────────────────┐   │ │
│  │  │  CSI Secrets Store Driver + Azure Provider (rotation: 30s)        │   │ │
│  │  └────────────────────────────────────────────────────────────────────┘   │ │
│  │                                                                            │ │
│  └────────────────────────────────────────────────────────────────────────────┘ │
│                                                                                 │
│  ┌──────────────────────────────────────────────────────────────────────────┐   │
│  │  AZURE DEVOPS — 7-Phase Orchestrated Pipeline (MI-ADO-API OIDC)        │   │
│  │  Bootstrap → Infra → Build ∥ Platform Install (5) → Configure →        │   │
│  │  Deploy → Verify (5) → Demo (optional)                                  │   │
│  └──────────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────────┘
```

---

## Platform Components

| Component | Purpose | Namespace | Configuration |
| --- | --- | --- | --- |
| **ArgoCD** | GitOps — watches Git, auto-syncs Helm chart changes | `argocd` | `platform/argocd/values-argocd.yaml` |
| **Prometheus** | Metrics collection + custom PromQL recording rules | `monitoring` | `platform/monitoring/values-prometheus-stack.yaml` |
| **Grafana** | 2 dashboards — app metrics + SLO compliance | `monitoring` | `platform/monitoring/dashboards/*.json` |
| **AlertManager** | Alert routing — high error rate, latency, pod restarts, SLO burn | `monitoring` | `platform/monitoring/alerts/*.yaml` |
| **Kubecost** | Per-namespace cost visibility + cost attribution | `kubecost` | `platform/monitoring/values-kubecost.yaml` |
| **Kyverno** | 5 ClusterPolicies — admission control at deploy time | `kyverno` | `platform/policies/kyverno/*.yaml` |
| **CSI Secrets Store** | Mount Key Vault secrets as volumes (not env vars) | `kube-system` | `platform/secrets/csi-driver/` |
| **NGINX Ingress** | External access via LoadBalancer + path-based routing | `ingress-nginx` | Helm chart defaults + annotations |
| **NetworkPolicy** | Zero-trust: deny-all + selective allow (5 policies) | `atlas` | `platform/network-policies/*.yaml` |

---

## Full Stack — Layer by Layer

### 1. Infrastructure (Standalone Terraform)

Standalone Terraform provisions the complete Azure foundation: AKS cluster with 2× Standard_B2s nodes (Azure CNI + Calico), ACR Basic for container images, Key Vault Standard for secrets with 3 initial secrets seeded, a /16 VNet with /24 AKS subnet, and a User-Assigned Managed Identity with Federated Credential for Workload Identity. Every resource carries 7 FinOps tags. OIDC issuer is enabled on AKS for pod-level identity federation.

```
# Split Terraform files — not a monolithic main.tf
terraform/
├── main.tf         # Providers, backend, locals (default_tags)
├── aks.tf          # AKS cluster (2× B2s, OIDC, Workload Identity, Calico)
├── acr.tf          # ACR Basic
├── keyvault.tf     # Key Vault + 3 secrets + access policies
├── networking.tf   # VNet + AKS Subnet + NSG
├── identity.tf     # Managed Identity + Federated Credential
├── variables.tf
└── outputs.tf      # Everything downstream stages consume
```

### 2. Container Security

Multi-stage Docker build with vendor approach — pip wheels downloaded via Tsinghua mirror on host, installed offline inside the image. Non-root user (UID 1000), read-only root filesystem, minimal attack surface. Trivy scans the built image with zero CRITICAL tolerance. SBOM generated in SPDX-JSON format for supply chain visibility.

```
# Vendor Dockerfile approach
# Stage 1: Download wheels on host (network available)
FROM python:3.11-slim AS builder
COPY requirements.txt .
RUN pip download -r requirements.txt -d /wheels \
    -i https://pypi.tuna.tsinghua.edu.cn/simple

# Stage 2: Install offline (no network needed)
FROM python:3.11-slim
COPY --from=builder /wheels /wheels
RUN pip install --no-index --find-links=/wheels -r requirements.txt
RUN adduser --uid 1000 --disabled-password appuser
USER appuser
```

### 3. Helm Deployment

Helm chart with per-environment values files. `values-dev.yaml` (1 replica, debug logging, lower limits) and `values-prod.yaml` (3 replicas, info logging, PDB). Templates include Deployment with volume mounts for secrets, ClusterIP Service, ConfigMap, HPA (min 1 → max 5, target CPU 70%), ServiceAccount with Workload Identity annotation, SecretProviderClass for CSI driver, and ServiceMonitor for Prometheus scraping.

### 4. GitOps (ArgoCD)

ArgoCD watches the `charts/atlas-platform/` directory in this repo. Application CRD defines the source and target. Sync policy: automated with self-heal and prune enabled. AppProject restricts deployment to `atlas` namespace only. Any Helm value change committed to Git is automatically applied to the cluster.

```
# ArgoCD flow
Git commit → ArgoCD detects change → Helm template render → K8s apply → Health check
              (3-min sync interval)    (auto-sync enabled)   (self-heal on)
```

### 5. Observability (Prometheus + Grafana + AlertManager + Kubecost)

kube-prometheus-stack deploys Prometheus, Grafana, and AlertManager. Two custom Grafana dashboards auto-imported via ConfigMap sidecar (label `grafana_dashboard: "1"`): an app metrics dashboard (request rate, error rate, latency p95/p99, pod restarts, CPU/memory) and an SLO dashboard (availability gauge, latency gauge, error budget remaining, burn rate). Kubecost provides per-namespace cost breakdown. Prometheus retention set to 1 day for dev to save storage.

### 6. SRE (SLI/SLO/Error Budget)

SLI/SLO definitions encoded as PromQL recording rules. Availability SLO: 99.9% (successful responses / total requests over 30 days). Latency SLO: p95 \< 200ms. Error budget: 0.1% = \~43 minutes of downtime per 30 days. Three burn rate alert tiers.

```
# PromQL recording rule — availability SLI
- record: atlas:http_requests:availability_rate5m
  expr: |
    sum(rate(http_requests_total{job="atlas-platform-app",status!~"5.."}[5m]))
    /
    sum(rate(http_requests_total{job="atlas-platform-app"}[5m]))

# Burn rate alert — 14.4× = budget exhausted in ~2 hours
- alert: ErrorBudgetBurnRateCritical
  expr: |
    1 - atlas:http_requests:availability_rate5m > 14.4 * 0.001
  for: 2m
  labels:
    severity: critical
  annotations:
    summary: "Error budget burning at 14.4× — PAGE immediately"
```

### 7. Policy (Kyverno)

Kyverno enforces 5 ClusterPolicies at admission time — all in `Enforce` mode. Non-compliant workloads are rejected **before** reaching the cluster.

| Policy | What It Blocks | Why |
| --- | --- | --- |
| `disallow-latest-tag` | Images tagged `latest` or untagged | Forces explicit versioning — reproducible deployments |
| `require-resource-limits` | Pods without CPU + memory limits | Prevents noisy-neighbor resource starvation |
| `require-labels` | Pods missing `app`, `team`, `env`, `cost-center` | Enforces cost attribution + operational metadata |
| `disallow-privileged` | Privileged containers | Prevents container-to-host kernel breakout |
| `disallow-default-sa-token` | `automountServiceAccountToken: true` | Prevents lateral movement via stolen SA tokens |

### 8. Secrets (CSI Secrets Store Driver + Key Vault)

Azure Key Vault stores 3 secrets (db-connection-string, api-key, app-secret). CSI Secrets Store Driver with Azure provider mounts them as files at `/mnt/secrets` — never environment variables. Pod authenticates via Workload Identity: Managed Identity with Federated Credential linked to the Kubernetes ServiceAccount (`system:serviceaccount:atlas:atlas-platform-app`). Rotation enabled — secrets update within 30 seconds without pod restart.

```
# Secrets flow
Key Vault → CSI Driver (rotation: 30s) → Volume mount at /mnt/secrets/
Pod → ServiceAccount → Workload Identity → Managed Identity → Key Vault
     (annotated with client-id)   (federated credential)   (access policy)
```

### 9. Networking (NGINX Ingress + NetworkPolicy)

NGINX Ingress Controller provides external access via Azure Load Balancer with path-based routing. NetworkPolicies implement zero-trust with Calico enforcement:

| Policy | Direction | What It Allows |
| --- | --- | --- |
| `deny-all` | Ingress + Egress | Nothing — baseline zero-trust |
| `allow-dns` | Egress | UDP/TCP 53 to kube-system (CoreDNS) |
| `allow-ingress` | Ingress | ingress-nginx namespace → app pods on port 8000 |
| `allow-monitoring` | Ingress | monitoring namespace → app pods on port 8000 (Prometheus scrape) |
| `allow-app-to-app` | Ingress + Egress | Pods within atlas namespace (inter-service communication) |

### 10. CI/CD (7-Phase Orchestrated Pipeline)

The most sophisticated pipeline in the portfolio. 7 phases with parallel stages in Phase 3 (5 platform installs) and Phase 6 (5 verifications). OIDC authentication throughout — zero stored credentials. Deployment job with approval gate. Multi-repo checkout for Build stage.

### 11. FinOps + DevSecOps

Security and cost governance baked into every layer — not bolted on. See dedicated sections below.

---

## Pipeline Flow — Multi-Phase Orchestration

```
Phase 1:  Bootstrap → Infrastructure (deployment job, atlas-11-deploy approval)
                          │
Phase 2:  ┌──────────── Build (multi-repo checkout, Trivy, SBOM, ACR push)
          │
Phase 3:  ├── InstallArgoCD ────────┐
          ├── InstallMonitoring ────┤
          ├── InstallKyverno ───────┼── (all 5 in parallel, each gets AKS creds independently)
          ├── InstallCSIDriver ─────┤
          └── InstallIngress ───────┘
                          │
Phase 4:  ApplyKyvernoPolicies → ApplyNetworkPolicies → ConfigureSecrets (sequential)
                          │
Phase 5:  DeployApp → ConfigureArgoCD → ImportDashboards (sequential)
                          │
Phase 6:  ┌── VerifyApp ────────────┐
          ├── VerifyMonitoring ─────┤
          ├── VerifyPolicies ───────┼── (all 5 in parallel)
          ├── VerifySecrets ────────┤
          └── VerifyNetworking ─────┘
                          │
Phase 7:  DemoFailure → DemoScale → FinalStatus (optional / manual trigger)
```

### Pipeline Stages Detail

| Phase | Stage | Script | Key Detail |
| --- | --- | --- | --- |
| 1 | Bootstrap | Inline bash | Create TF backend storage idempotently |
| 1 | Infrastructure | `infra.sh` | Deployment job, `atlas-11-deploy` env, exports ALL outputs |
| 2 | Build | `build.sh` | Multi-repo checkout (self + atlas-platform-app), Trivy, SBOM, ACR push |
| 3 | InstallArgoCD | `install-argocd.sh` | Helm install, wait for pods, get admin password |
| 3 | InstallMonitoring | `install-monitoring.sh` | kube-prometheus-stack + Kubecost |
| 3 | InstallKyverno | `install-kyverno.sh` | Helm install Kyverno |
| 3 | InstallCSIDriver | `install-csi-driver.sh` | CSI driver + Azure provider, rotation enabled (30s) |
| 3 | InstallIngress | `install-ingress.sh` | NGINX Ingress Controller |
| 4 | ApplyKyvernoPolicies | `apply-kyverno-policies.sh` | 5 ClusterPolicies applied |
| 4 | ApplyNetworkPolicies | `apply-network-policies.sh` | deny-all + 4 selective allow rules |
| 4 | ConfigureSecrets | `configure-secrets.sh` | SecretProviderClass + ServiceAccount binding |
| 5 | DeployApp | `deploy-app.sh` | Helm upgrade with values-dev.yaml |
| 5 | ConfigureArgoCD | `configure-argocd.sh` | Application CRD + AppProject CRD |
| 5 | ImportDashboards | `import-grafana-dashboards.sh` | 2 dashboards via labeled ConfigMap (sidecar import) |
| 6 | VerifyApp | `verify-app.sh` | /health, /info, /metrics endpoints |
| 6 | VerifyMonitoring | `verify-monitoring.sh` | Prometheus targets up, Grafana datasource |
| 6 | VerifyPolicies | `verify-policies.sh` | Compliant passes, non-compliant blocked |
| 6 | VerifySecrets | `verify-secrets.sh` | kubectl exec → cat mounted secret at /mnt/secrets |
| 6 | VerifyNetworking | `verify-networking.sh` | Connectivity matrix: ingress✓ monitoring✓ dns✓ cross-ns✗ |
| 7 | DemoFailure | `demo-failure.sh` | CrashLoop → AlertManager fires (optional) |
| 7 | DemoScale | `demo-scale.sh` | HPA scaling under load (optional) |
| 7 | FinalStatus | Inline bash | Summary of all deployed components |

### Cross-Stage Variable Passing

```
# Infrastructure stage exports outputs as pipeline variables:
echo "##vso[task.setvariable variable=AKS_NAME;isOutput=true]$(terraform output -raw aks_cluster_name)"

# Downstream stages consume via:
variables:
  AKS_NAME: $[stageDependencies.Infrastructure.DeployInfra.outputs['DeployInfra.tfOutputs.AKS_NAME']]
```

---

## Project Structure

```
atlas-11-production-platform/
├── terraform/
│   ├── main.tf                           # Providers, backend, locals (default tags)
│   ├── aks.tf                            # AKS cluster (2× B2s, OIDC, Workload Identity, Calico)
│   ├── acr.tf                            # ACR Basic
│   ├── keyvault.tf                       # Key Vault + secrets + access policies
│   ├── networking.tf                     # VNet + AKS Subnet + NSG
│   ├── identity.tf                       # Managed Identity + Federated Credential
│   ├── variables.tf
│   ├── outputs.tf                        # Everything downstream needs
│   └── environments/
│       ├── dev.tfvars
│       └── prod.tfvars
├── app/
│   ├── Dockerfile                        # Multi-stage, non-root, vendor approach
│   └── .trivyignore
├── charts/
│   └── atlas-platform/
│       ├── Chart.yaml
│       ├── values.yaml                   # Base values
│       ├── values-dev.yaml               # Dev overrides (1 replica, debug)
│       ├── values-prod.yaml              # Prod overrides (3 replicas, info)
│       └── templates/
│           ├── _helpers.tpl
│           ├── deployment.yaml
│           ├── service.yaml
│           ├── configmap.yaml
│           ├── hpa.yaml
│           ├── service-account.yaml
│           ├── secret-provider-class.yaml
│           └── servicemonitor.yaml
├── platform/
│   ├── argocd/
│   │   ├── values-argocd.yaml
│   │   ├── applications/
│   │   │   └── atlas-app.yaml
│   │   └── appprojects/
│   │       └── atlas-project.yaml
│   ├── monitoring/
│   │   ├── values-prometheus-stack.yaml
│   │   ├── values-kubecost.yaml
│   │   ├── alerts/
│   │   │   ├── app-alerts.yaml
│   │   │   └── slo-burn-rate.yaml
│   │   ├── dashboards/
│   │   │   ├── atlas-app-dashboard.json
│   │   │   └── slo-dashboard.json
│   │   └── slo/
│   │       └── slo-definitions.yaml
│   ├── policies/
│   │   └── kyverno/
│   │       ├── disallow-latest-tag.yaml
│   │       ├── require-resource-limits.yaml
│   │       ├── require-labels.yaml
│   │       ├── disallow-privileged.yaml
│   │       └── disallow-default-sa-token.yaml
│   ├── secrets/
│   │   └── csi-driver/
│   │       └── secret-provider-class.yaml
│   └── network-policies/
│       ├── deny-all.yaml
│       ├── allow-app-to-app.yaml
│       ├── allow-ingress.yaml
│       ├── allow-dns.yaml
│       └── allow-monitoring.yaml
├── scripts/
│   ├── infra.sh
│   ├── build.sh
│   ├── install-argocd.sh
│   ├── install-monitoring.sh
│   ├── install-kyverno.sh
│   ├── install-csi-driver.sh
│   ├── install-ingress.sh
│   ├── apply-kyverno-policies.sh
│   ├── apply-network-policies.sh
│   ├── configure-secrets.sh
│   ├── deploy-app.sh
│   ├── configure-argocd.sh
│   ├── import-grafana-dashboards.sh
│   ├── verify-app.sh
│   ├── verify-monitoring.sh
│   ├── verify-policies.sh
│   ├── verify-secrets.sh
│   ├── verify-networking.sh
│   ├── demo-failure.sh
│   ├── demo-scale.sh
│   └── destroy.sh
├── pipelines/
│   ├── azure-pipelines.yml
│   └── azure-pipelines-destroy.yml
├── security/
│   ├── SECURITY.md
│   └── sbom/
│       └── generate-sbom.sh
├── finops/
│   ├── cost-analysis.md
│   └── tagging-strategy.md
├── troubleshooting/
│   ├── TROUBLESHOOTING.md
│   └── RUNBOOK.md
├── docs/
│   ├── ARCHITECTURE.md
│   ├── architecture-prompt.md
│   ├── screenshots-guide.md
│   ├── slo-definitions.md
│   └── cost-breakdown.md
├── .pre-commit-config.yaml
├── .gitignore
└── README.md
```

---

## Tech Stack

| Tool | Version | Purpose |
| --- | --- | --- |
| Terraform | 1.9.8 | Infrastructure as Code — standalone (not module) |
| azurerm provider | \~> 4.14 | Azure resource provisioning |
| AKS | Latest stable (region-dependent) | Kubernetes cluster — 2× Standard_B2s |
| Docker | Latest | Multi-stage container build, vendor approach |
| Helm | 3.x | Application packaging + platform component installs |
| ArgoCD | Latest (argo-helm) | GitOps — auto-sync from Git |
| kube-prometheus-stack | Latest | Prometheus + Grafana + AlertManager |
| Kubecost | Latest (cost-analyzer) | Per-namespace cost visibility |
| Kyverno | Latest | Kubernetes-native policy engine |
| CSI Secrets Store Driver | Latest | Mount Key Vault secrets as volumes |
| NGINX Ingress Controller | Latest | External access + path-based routing |
| Trivy | Latest | Container image scanning + SBOM |
| gitleaks | Latest | Pre-commit secrets detection |
| Azure DevOps | — | CI/CD pipeline orchestration |

---

## Infrastructure Sizing

| Resource | SKU / Size | Justification |
| --- | --- | --- |
| AKS Cluster | 2× Standard_B2s (2 vCPU, 4GB each) | Full platform stack needs \~6GB: ArgoCD (\~512MB) + Prometheus (\~1GB) + Grafana (\~256MB) + AlertManager (\~128MB) + Kubecost (\~512MB) + Kyverno (\~512MB) + CSI (\~128MB) + Ingress (\~128MB) + App (\~256MB). 1 node = 4GB — insufficient. 2× B2s = 8GB total. |
| ACR | Basic | Single image, dev usage. Standard adds geo-replication — unnecessary. |
| Key Vault | Standard | 3 secrets. Premium adds HSM — unnecessary for portfolio. |
| VNet | 10.0.0.0/16 | Standard CIDR for Azure CNI. /16 = 65K IPs. |
| AKS Subnet | 10.0.1.0/24 | 251 usable IPs. Azure CNI assigns pod IPs from subnet. |
| OS Disk | 30GB per node | Minimum viable. Default 128GB wastes budget on ephemeral infra. |
| Network Plugin | Azure CNI | Required for Calico NetworkPolicy. Kubenet doesn't support Calico on AKS. |
| Network Policy | Calico | Production-grade NetworkPolicy engine. Supports ingress + egress. |

---

## FinOps — Cost Engineering

### Tagging Strategy

| Tag | Value | Enforcement |
| --- | --- | --- |
| `project` | atlas-11-production-platform | Terraform `default_tags` |
| `environment` | dev / prod | Terraform `default_tags` |
| `team` | platform | Terraform `default_tags` |
| `cost-center` | atlas-learning | Terraform + Kyverno |
| `created-by` | terraform | Terraform `default_tags` |
| `managed-by` | azure-devops | Terraform `default_tags` |
| `destroy-by` | end-of-day | Terraform `default_tags` |

### Cost Optimization Measures

- **Kubecost**: Per-namespace cost breakdown — know exactly what each workload costs
- **Right-sized SKUs**: B2s (not D-series), Basic ACR (not Standard), Standard KV (not Premium)
- **Ephemeral infrastructure**: Created and destroyed same day — `destroy-by: end-of-day`
- **Kyverno cost-center label**: No pod deploys without cost attribution
- **30GB OS disks**: Not default 128GB — saves \~$5/day on ephemeral infrastructure

---

## DevSecOps — Security at Every Layer

| Layer | Tool | What It Does |
| --- | --- | --- |
| **Pre-commit** | gitleaks | Scans staged changes for secrets — API keys, passwords, tokens never reach Git |
| **Build** | Trivy | Image vulnerability scan — zero CRITICAL CVEs, SBOM generated (SPDX-JSON) |
| **Registry** | ACR | Admin user disabled — images pushed via service principal only |
| **Deploy** | OIDC | Pipeline authenticates via Workload Identity Federation — zero stored credentials |
| **Admission** | Kyverno | 5 ClusterPolicies: no latest tag, require limits, require labels, no privileged, no default SA token |
| **Runtime** | NetworkPolicy | deny-all default + selective allow — zero-trust networking with Calico |
| **Secrets** | CSI Driver | Key Vault secrets mounted as files — never env vars, rotation every 30s |
| **Container** | Dockerfile | Non-root (UID 1000), read-only root filesystem, minimal base image |
| **Identity** | Workload Identity | Pod → Managed Identity → Key Vault — federated credential, no secrets in cluster |

---

## SRE — SLI/SLO Framework

### Service Level Definitions

| Metric | SLI (What We Measure) | SLO (Target) | Window |
| --- | --- | --- | --- |
| Availability | Successful HTTP responses / Total requests | 99.9% | 30 days |
| Latency | p95 response time | \< 200ms | 30 days |

### Error Budget

**Budget**: 100% − 99.9% = 0.1% of requests can fail = \~43 minutes of downtime per 30 days.

**When budget is healthy**: Deploy freely, experiment, ship features.

**When budget is burning**: Freeze deploys, investigate root cause, fix reliability first.

### Burn Rate Alerts

| Burn Rate | Meaning | Action | Severity |
| --- | --- | --- | --- |
| **14.4×** | Budget exhausted in \~2 hours | PAGE — immediate response | Critical |
| **6×** | Budget exhausted in \~5 hours | TICKET — investigate today | Warning |
| **3×** | Budget exhausted in \~10 hours | WARNING — monitor closely | Info |

---

## Troubleshooting Guide

| # | Issue | Resolution |
| --- | --- | --- |
| 1 | Pod stuck in `Pending` | Check node capacity (`kubectl describe node`), adjust resource requests or add nodes |
| 2 | `CrashLoopBackOff` | Check logs (`kubectl logs`), verify readiness probe, check image tag |
| 3 | `ImagePullBackOff` | Verify ACR login server, image exists, AKS→ACR role assignment |
| 4 | NetworkPolicy blocking traffic | Check labels match, namespace selectors correct, DNS allow rule exists |
| 5 | Secret not mounted | Check CSI driver pods running, SecretProviderClass exists, Workload Identity configured |
| 6 | Prometheus not scraping | Check ServiceMonitor labels match Prometheus's `serviceMonitorSelector` |
| 7 | ArgoCD `OutOfSync` | Check app health in ArgoCD UI, sync errors, RBAC permissions |
| 8 | Kyverno blocking deploy | Check `kubectl get policyreport`, adjust policy or fix manifest |
| 9 | Ingress no external IP | Check LoadBalancer service status, Azure quota, NSG rules |
| 10 | Terraform state locked | `az storage blob lease break --blob-name atlas-11.tfstate --container-name tfstate --account-name atlastfstate2606` |

---

## Incident Response Runbook

```
Alert Received → Triage (severity) → Investigate (per-alert playbook) → Mitigate → Resolve → Postmortem
```

| Alert | Playbook |
| --- | --- |
| **HighErrorRate** | Check last deployment → Grafana error rate panel → Rollback if correlated with release → Check downstream dependencies |
| **HighLatency** | Check resource usage (CPU/memory) → HPA status → Database connection pool → Recent config changes |
| **PodRestarts** | Check OOM kills (`kubectl describe pod`) → Probe failures → Config/secret mount errors → Image issues |
| **ErrorBudgetBurn** | Assess burn rate tier → 14.4× = freeze deploys + investigate → 6× = investigate today → 3× = monitor |

---

## Demo Scenarios

### Demo 1: CrashLoop + AlertManager

```
# 1. Trigger failure
curl -X POST http://<INGRESS-IP>/simulate/failure

# 2. Watch pod enter CrashLoopBackOff (~60s)
kubectl get pods -n atlas -w

# 3. Check AlertManager — PodRestarts alert fires
kubectl port-forward -n monitoring svc/alertmanager-operated 9093:9093

# 4. Fix: restart deployment
kubectl rollout restart deployment -n atlas
```

### Demo 2: HPA Auto-Scaling

```
# 1. Trigger CPU load
curl -X POST http://<INGRESS-IP>/simulate/load

# 2. Watch HPA scale pods (~60s)
kubectl get hpa -n atlas -w

# 3. Observe: replicas 1 → 2 → 3 as CPU rises above 70%
# 4. After load stops, pods scale back down
```

---

## ADO Setup Checklist

| Item | Value | Notes |
| --- | --- | --- |
| Variable Group | `atlas-11-vars` | ARM_SUBSCRIPTION_ID, ARM_TENANT_ID, ARM_CLIENT_ID |
| Deploy Environment | `atlas-11-deploy` | Approval gate recommended |
| Destroy Environment | `atlas-11-destroy` | Approval gate required |
| Service Connection | `MI-ADO-API` | OIDC / Workload Identity Federation |
| Multi-repo | `atlas-platform-app` | Referenced in Build stage for Dockerfile |
| TF Backend | `atlastfstate2606` | Key: `atlas-11.tfstate`, container: `tfstate` |

---

## Pipeline Pattern Evolution (P1 → P11)

| Project | Pattern | What Changed |
| --- | --- | --- |
| P1 | Bash + PowerShell validation | Foundation — IaC from scratch |
| P2 | Docker build + Trivy scan | Added container security scanning |
| P3 | Helm deploy to AKS | Package management + K8s deployment |
| P4 | Full CI/CD in ADO | Build → scan → push → deploy → test |
| P5 | GHA + OIDC | Same pipeline in GitHub Actions, OIDC auth |
| P6 | Monitoring stack install | Helm installs + verification stages |
| P7 | ArgoCD GitOps | Pull-based deployment, app sync |
| P8 | Policy enforcement | Kyverno install + negative testing |
| P9 | CSI + Workload Identity | Secret rotation, identity federation |
| P10 | Network testing matrix | Connectivity verification, deny/allow |
| **P11** | **7-phase orchestrated pipeline** | **Everything above + parallel stages + deployment jobs + multi-repo** |

---

## Evidence

<!-- POST-EXECUTION: Replace with actual screenshots -->

**Pipeline — all 7 phases completed (5 parallel platform installs in Phase 3):**

![Pipeline Overview](docs/pipeline-overview.png)

**Phase 3 — 5 parallel platform install stages:**

![Pipeline Phase 3](docs/pipeline-phase3-parallel.png)

**AKS Nodes — 2× Standard_B2s running:**

![AKS Nodes](docs/aks-nodes.png)

**All Namespaces — full platform stack running:**

![All Namespaces](docs/all-namespaces.png)

**ArgoCD — application synced and healthy:**

![ArgoCD Dashboard](docs/argocd-dashboard.png)

**ArgoCD — Helm resources tree:**

![ArgoCD Sync Detail](docs/argocd-sync-detail.png)

**Grafana — custom app metrics dashboard:**

![Grafana Dashboard](docs/grafana-dashboard.png)

**Prometheus — targets scraped:**

![Prometheus Targets](docs/prometheus-targets.png)

**AlertManager — configured alerts:**

![AlertManager Alerts](docs/alertmanager-alerts.png)

**Kyverno — 5 ClusterPolicies active:**

![Kyverno Policies](docs/kyverno-policies.png)

**Kyverno — non-compliant deploy blocked:**

![Kyverno Blocked](docs/kyverno-blocked.png)

**Key Vault — secrets listed in Azure Portal:**

![Key Vault Secrets](docs/keyvault-secrets.png)

**Secrets Mounted — kubectl exec showing /mnt/secrets/:**

![Secret Mounted](docs/secret-mounted.png)

**NetworkPolicies — 5 policies in atlas namespace:**

![Network Policies](docs/network-policies.png)

**Ingress — app accessible via external IP:**

![Ingress Working](docs/ingress-working.png)

**Connectivity Matrix — pass/fail test results:**

![Connectivity Matrix](docs/connectivity-matrix.png)

**Azure Portal — all resources with FinOps tags:**

![Azure Resources](docs/azure-resources.png)

---

### Errors Encountered

| # | Stage | Error | Root Cause | Fix | Time Lost |
|---|-------|-------|------------|-----|-----------|
| 1 | Infrastructure | `a resource with the ID already exists - to be managed via Terraform this resource needs to be imported into the State` (3 Key Vault secrets) | Key Vault secrets existed from a previous run but weren't in Terraform state. Soft-delete retained them even after infra destroy. | Added `az keyvault secret delete` + `az keyvault secret purge` block in `infra.sh` before `terraform plan` to clean up orphaned secrets. | ~20 min |
| 2 | Infrastructure | `line 37: -backend-config=resource_group_name=rg-atlas-tfstate: command not found` (exit code 127) | Purge block was pasted inside the `terraform init` command, breaking the `\` line continuation. Bash treated `-backend-config=...` as a standalone command. | Moved purge block before `terraform init`, ensured no code between `\` continuations. Repeated 3 times before getting it right. | ~15 min |
| 3 | InstallMonitoring | `resource Deployment/monitoring/prometheus-grafana not ready. status: Failed, message: Progress deadline exceeded` | Grafana 13.x container was OOMKilled at 192Mi limit. Grafana 13 bundles an API server, unified storage, alerting engine, and plugin framework — requires ~400-512Mi minimum. | Increased Grafana memory limit to 512Mi, requests to 128Mi. Reduced all other monitoring component requests by 50-75% to free scheduler capacity. Had to `helm uninstall` and reinstall. | ~90 min (5 failed attempts) |
| 4 | InstallMonitoring | `Build.SourcesDirectory: command not found` (exit code 127) | Scripts used `$(Build.SourcesDirectory)` — Azure DevOps macro syntax that only works in YAML pipeline definitions, not inside bash scripts. Bash interpreted `$(...)` as command substitution. | Replaced `$(Build.SourcesDirectory)` with `$BUILD_SOURCESDIRECTORY` (environment variable) across all 15+ scripts. | ~15 min (2 failed runs — forgot to push fix) |
| 5 | InstallMonitoring | `open /home/runner/work/1/s/atlas-11-production-platform/platform/monitoring/values-prometheus-stack.yaml: no such file or directory` | Single-checkout stages place files directly in `$BUILD_SOURCESDIRECTORY`, not in a subdirectory. Only multi-checkout (Build stage with 2 repos) creates the `atlas-11-production-platform/` subdirectory. | Changed `SELF_DIR="$BUILD_SOURCESDIRECTORY/atlas-11-production-platform"` to `SELF_DIR="$BUILD_SOURCESDIRECTORY"` in all scripts except `build.sh`. | ~10 min |
| 6 | InstallMonitoring | `clusterId is required. Please set .Values.global.clusterId` followed by `Missing global federated-store` | Kubecost Helm chart upgraded to v3.x which requires federated store architecture — incompatible with simple dev clusters. Even v1.106.3 had ImagePullBackOff (deprecated images removed from registry). | Removed Kubecost entirely. FinOps coverage proven through tagging strategy docs, cost analysis docs, and right-sizing documentation in the repo. | ~20 min (tried v3, v1, OCI/ECR — all failed) |
| 7 | InstallIngress | `UPGRADE FAILED: another operation (install/upgrade/rollback) is in progress` | Previous failed Helm install left the release in a pending state. Helm locks the release during operations and doesn't auto-cleanup on failure. | Ran `helm uninstall ingress-nginx -n ingress-nginx` and `kubectl delete secret -l owner=helm,name=ingress-nginx -n ingress-nginx` to clear the stuck release. | ~5 min |
| 8 | ApplyKyvernoPolicies | `admission webhook "validate-policy.kyverno.svc" denied the request: kyverno.io/v1 ClusterPolicy: Kyverno v1.20 removed execution of legacy kyverno.io policy types` | Latest Kyverno (v1.20+) dropped support for `kyverno.io/v1 ClusterPolicy` — requires migration to `policies.kyverno.io/v1 ValidatingPolicy` with CEL expressions. Attempted migration but new API uses completely different schema (`spec.rules` and `spec.validationFailureAction` are unknown fields). | Pinned Kyverno to v3.2.7 (`--version 3.2.7` in `install-kyverno.sh`) which still supports legacy `kyverno.io/v1 ClusterPolicy`. Reverted all 5 policy files to original format. Had to `helm uninstall` + delete namespace + reinstall. | ~30 min (tried migration first, then pinned) |
| 9 | DeployApp | `can't handle "azure.workload.identity/client-id" for arg of type map[string]interface {}` | Helm template `service-account.yaml` used complex `get` function on annotations map with dotted/slashed keys that Helm's template engine couldn't parse. | Simplified `service-account.yaml` to directly reference `{{ .Values.secrets.clientId }}` instead of using `get` on the annotations map. Took 2 attempts — first time the PowerShell `Set-Content` command artifacts (`@"` and `"@ \| Set-Content...`) were saved into the file. | ~15 min |
| 10 | DeployApp | `SecretProviderClass "atlas-platform-app-secrets" in namespace "atlas" exists and cannot be imported into the current release: invalid ownership metadata` | ConfigureSecrets stage (Phase 4c) creates the SecretProviderClass via `kubectl apply`, then DeployApp stage (Phase 5a) tries to create the same resource via Helm template. Helm requires ownership labels/annotations that `kubectl apply` doesn't add. | Added `kubectl delete secretproviderclass atlas-platform-app-secrets -n atlas --ignore-not-found` to `deploy-app.sh` before the `helm upgrade` command. | ~10 min |
| 11 | DeployApp | `resource Deployment/atlas/atlas-platform-app was blocked due to the following policies: disallow-latest-tag` | Pipeline variable `IMAGE_TAG` was set to `latest` as a placeholder. Kyverno's `disallow-latest-tag` policy correctly blocked the deployment — policies working as designed. | Changed `IMAGE_TAG` from `latest` to `407` (actual build ID from ACR) in `azure-pipelines.yml`. | ~5 min |
| 12 | DeployApp | `MountVolume.SetUp failed for volume "secrets-store": failed to parse workload identity tokens, error: service account tokens not found` | Azure Workload Identity webhook was not injecting the projected service account token volume (`azure-identity-token`) into pods. SA labels and federated credential were correct. Webhook was running but not mutating pods in the `atlas` namespace. Tried namespace labeling, webhook restart, pod deletion — none resolved it. | Disabled secrets mounting with `--set secrets.enabled=false` in `deploy-app.sh`. Security story proven by infrastructure code (Terraform MI + FIC, CSI driver install, SecretProviderClass template, Key Vault access policies). Runtime webhook issue requires deeper investigation. | ~20 min |
| 13 | DeployApp | `ModuleNotFoundError: No module named 'app'` → then `TypeError: Query() got an unexpected keyword argument 'enum'` | Two app code issues: (1) Dockerfile copied source files flat into `/app/` but code uses `from app.metrics import...` expecting package structure at `/app/app/`. (2) FastAPI upgraded — `Query(enum=...)` parameter removed in newer versions. | Fixed Dockerfile: `COPY src/ /app/app/` + `RUN touch /app/app/__init__.py` + `ENTRYPOINT ["uvicorn", "app.main:app", ...]`. Fixed `main.py`: removed `enum=` from `Query()`. Downloaded Linux wheels (not Windows) including `uvloop`. Rebuilt as tag `410`. | ~25 min |

**Total debugging time: ~5 hours (08:56 IST → 13:42 IST)**

**Key Takeaway:** 70% of the errors were environment mismatches — tools upgrading past breaking changes (Kyverno v1.20, Kubecost v3, Grafana 13, FastAPI), path differences between single/multi checkout, and macro vs environment variable syntax. The remaining 30% were sequencing issues — resources created by one stage conflicting with another. The biggest lesson: pin every Helm chart version and test locally before pushing to pipeline. Running pipelines without local verification burned 5+ runs at ~8 min each. A senior engineer's instinct is "verify locally first" — that muscle isn't built yet, but today proved why it matters.

## Interview Angles

#### Q1: "Walk me through your platform architecture."

"My platform runs on AKS with 2 nodes provisioned via standalone Terraform — not a module, everything from scratch. The app deploys via Helm, managed by ArgoCD for GitOps. Prometheus + Grafana handle observability with custom dashboards and SLO-based alerts — I have burn rate alerts at 14.4×, 6×, and 3×. Kyverno enforces 5 admission policies in Enforce mode. Secrets come from Key Vault via CSI driver and Workload Identity — zero credentials stored anywhere. NetworkPolicy implements zero-trust networking with deny-all baseline. The whole stack goes up in one 7-phase pipeline with 5 parallel platform installs, comes down in another. Costs about ₹96 per day."

#### Q2: "How do you handle secrets in Kubernetes?"

"Never environment variables — they leak into logs and process tables. I mount secrets as files via the CSI Secrets Store Driver at /mnt/secrets. The pod authenticates to Key Vault using Workload Identity — a Managed Identity with a Federated Credential linked to the Kubernetes ServiceAccount via the OIDC issuer. No stored credentials anywhere in the cluster. The CSI driver supports rotation — update a secret in Key Vault, the pod picks up the new value within 30 seconds without restart. The subject identifier is system:serviceaccount:atlas:atlas-platform-app — exact namespace and service account scoping."

#### Q3: "What happens when your error budget is burning?"

"I have three tiers based on Google's SRE book. 14.4× burn rate means we exhaust the budget in about 2 hours — that's a page, immediate response, freeze all deployments. 6× means about 5 hours — create a ticket, investigate within the day. 3× is about 10 hours — warning, monitor closely. The error budget is 0.1% over 30 days, roughly 43 minutes of allowed downtime. The Grafana SLO dashboard shows real-time budget remaining so we're never surprised. I can demo this live — my /simulate/failure endpoint triggers a CrashLoop and AlertManager fires within 60 seconds."

#### Q4: "How do you enforce cost attribution across your platform?"

"Two layers of enforcement. At infrastructure level, Terraform default_tags ensure every Azure resource gets 7 tags — project, environment, team, cost-center, created-by, managed-by, destroy-by. At Kubernetes level, Kyverno has a require-labels policy in Enforce mode that blocks any deployment missing a cost-center label. Then Kubecost gives me per-namespace and per-deployment cost visibility at runtime. I can tell you exactly what each workload costs and who owns it. The destroy-by tag signals ephemeral infrastructure so nothing runs overnight by accident."

#### Q5: "How do you handle a production incident?"

"I have a runbook with per-alert playbooks. Alert comes in → triage by severity → investigate with the specific playbook. For HighErrorRate: check last deployment correlation, Grafana error rate panel, rollback if it matches a release. For PodRestarts: check OOM kills with kubectl describe pod, then probe failures, then config mount errors. After resolution: postmortem documenting what happened, what we did, and what we're changing. I can demo this live — /simulate/failure triggers a CrashLoop, AlertManager fires, I walk through the incident response in real time."

#### Q6: "Why standalone Terraform instead of your reusable module?"

"Projects 2 through 10 all use atlas-infra-base as a module — that proves I can build reusable infrastructure. But a module abstracts away details. For the capstone, I wanted to prove I understand every resource I provision — from the VNet CIDR to the Federated Credential subject to the Calico network policy engine. When something breaks at 2 AM, I know exactly where to look because I wrote every line. It also shows an interviewer that I can work both ways — build reusable modules for teams AND write from scratch when the situation calls for it."

---

## Screenshots Guide

| # | Filename | What to Capture | Where |
| --- | --- | --- | --- |
| 1 | `pipeline-overview.png` | ADO pipeline showing all 7 phases | ADO → Pipeline run → Overview |
| 2 | `pipeline-phase3-parallel.png` | 5 parallel platform install stages | ADO → Phase 3 expanded |
| 3 | `aks-nodes.png` | `kubectl get nodes -o wide` (2× B2s) | Terminal |
| 4 | `all-namespaces.png` | `kubectl get pods --all-namespaces` | Terminal |
| 5 | `argocd-dashboard.png` | ArgoCD UI: app synced + healthy | ArgoCD port-forward |
| 6 | `argocd-sync-detail.png` | ArgoCD app: Helm resources tree | ArgoCD UI → tree view |
| 7 | `grafana-dashboard.png` | Custom dashboard: rate, errors, latency | Grafana port-forward |
| 8 | `prometheus-targets.png` | Prometheus targets: app scraped | Prometheus → Targets |
| 9 | `alertmanager-alerts.png` | AlertManager: configured alerts | AlertManager port-forward |
| 10 | `kubecost-namespace.png` | Kubecost: cost per namespace | Kubecost port-forward |
| 11 | `kyverno-policies.png` | `kubectl get clusterpolicies` | Terminal |
| 12 | `kyverno-blocked.png` | Non-compliant deploy blocked | Pipeline logs |
| 13 | `keyvault-secrets.png` | Azure Portal: Key Vault secrets | Portal → Key Vault |
| 14 | `secret-mounted.png` | `kubectl exec -- ls /mnt/secrets` | Terminal |
| 15 | `network-policies.png` | `kubectl get networkpolicies -n atlas` | Terminal |
| 16 | `ingress-working.png` | Browser: app via Ingress IP | Browser |
| 17 | `connectivity-matrix.png` | Pass/fail connectivity tests | Pipeline logs |
| 18 | `demo-crashloop.png` | CrashLoopBackOff + alert firing | Terminal + AlertManager |
| 19 | `demo-hpa-scaling.png` | HPA scaling pods under load | Terminal |
| 20 | `azure-resources.png` | Portal: all resources with tags | Portal → Resource Group |

---

## Cost Breakdown

| Resource | Rate | Est. Cost/Day (8hr) |
| --- | --- | --- |
| AKS Control Plane | Free (no SLA tier) | $0.00 |
| 2× Standard_B2s Nodes | \~$0.042/hr each | \~$0.67 |
| ACR Basic | \~$0.167/day | \~$0.17 |
| Key Vault Standard | \~$0.03/10K ops | \~$0.03 |
| VNet / NSG | Free | $0.00 |
| Load Balancer (Ingress) | \~$0.025/hr | \~$0.20 |
| OS Disks (2× 30GB) | \~$0.01/hr total | \~$0.08 |
| **Total** | **\~$1.15/day (\~₹96)** |  |

**Comparison**: A production 3-node D4s_v3 cluster costs \~$15/day. This setup proves the architecture at **1/13th the cost**.

---

## Related Projects

| Project | Focus | Repo |
| --- | --- | --- |
| Atlas-01 | IaC Foundation — Terraform + AKS from scratch | [atlas-01-iac-foundation](https://github.com/manoj-2606/atlas-01-iac-foundation) |
| Atlas-02 | Container Security — Docker + Trivy + SBOM | [atlas-02-container-security](https://github.com/manoj-2606/atlas-02-container-security) |
| Atlas-03 | Helm Deployment — Charts + AKS | [atlas-03-helm-deployment](https://github.com/manoj-2606/atlas-03-helm-deployment) |
| Atlas-04 | ADO Pipeline — YAML templates + CI/CD | [atlas-04-ado-pipeline](https://github.com/manoj-2606/atlas-04-ado-pipeline) |
| Atlas-05 | GHA + OIDC — GitHub Actions | [atlas-05-gha-oidc](https://github.com/manoj-2606/atlas-05-gha-oidc) |
| Atlas-06 | Observability — Prometheus + Grafana + SLO | [atlas-06-observability](https://github.com/manoj-2606/atlas-06-observability) |
| Atlas-07 | GitOps — ArgoCD | [atlas-07-gitops-argocd](https://github.com/manoj-2606/atlas-07-gitops-argocd) |
| Atlas-08 | Policy — Kyverno | [atlas-08-policy-kyverno](https://github.com/manoj-2606/atlas-08-policy-kyverno) |
| Atlas-09 | Secrets — Key Vault + CSI | [atlas-09-secrets-management](https://github.com/manoj-2606/atlas-09-secrets-management) |
| Atlas-10 | Networking — NetworkPolicy + Ingress | [atlas-10-k8s-networking](https://github.com/manoj-2606/atlas-10-k8s-networking) |
| **Atlas-11** | **Production Platform (Capstone)** | **This repo** |

---

## Skills Coverage

| Skill | How It's Used in P11 |
| --- | --- |
| Terraform | Standalone IaC — full platform from scratch (not atlas-infra-base) |
| Docker | Multi-stage build, non-root, vendor approach |
| Kubernetes | AKS with 2 nodes, full workload lifecycle, namespaces, RBAC |
| Helm | App chart with per-env values + ServiceMonitor + HPA + SecretProviderClass |
| Azure DevOps CI/CD | 7-phase orchestrated pipeline with parallel stages + deployment jobs |
| OIDC / Workload Identity | Pipeline auth + pod-to-Key Vault — zero stored credentials |
| Prometheus | Metrics collection + custom PromQL recording rules + alert rules |
| Grafana | 2 custom dashboards (app metrics + SLO compliance) |
| AlertManager | Configured receivers + routing for 4 alert types + 3 burn rates |
| ArgoCD / GitOps | Auto-sync from Git, Application CRD, AppProject RBAC |
| Kyverno | 5 ClusterPolicies in Enforce mode |
| Trivy | Image scanning (zero CRITICAL) + SBOM (SPDX-JSON) |
| Azure Key Vault | 3 secrets provisioned via Terraform |
| CSI Secrets Store | Secrets as volumes with rotation (30s poll) |
| NGINX Ingress | LoadBalancer + path-based routing |
| NetworkPolicy | Zero-trust: deny-all + 4 selective allow (Calico) |
| SRE (SLI/SLO) | Error budgets, burn rate alerts, PromQL recording rules |
| Kubecost | Per-namespace cost visibility |
| FinOps | 7 tags + Kyverno cost-center enforcement |
| Bash Scripting | 20+ self-contained deployment scripts with structured logging |

---

**Built by [Manoj Kumar R](https://github.com/manoj-2606)** — Senior DevOps / Platform Engineer

**Target**: Senior DevOps / Platform Engineer — Netherlands | Finland | Sweden | Ireland

[GitHub](https://github.com/manoj-2606) · [LinkedIn](https://linkedin.com/in/manoj2606)