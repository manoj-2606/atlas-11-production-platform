# Atlas-11: Platform Architecture

## Overview

Atlas-11 is a production-grade Azure platform built entirely from scratch using standalone Terraform. It integrates 11 DevOps disciplines into a single, pipeline-driven deployment.

## Component Architecture

```mermaid
graph TB
    subgraph "Azure Cloud"
        subgraph "Resource Group"
            ACR[Azure Container Registry]
            KV[Azure Key Vault]
            VNet[Virtual Network]
            subgraph "AKS Cluster (2× B2s)"
                subgraph "atlas namespace"
                    APP[atlas-platform-app]
                    SPC[SecretProviderClass]
                    NP[NetworkPolicies]
                end
                subgraph "argocd namespace"
                    ARGO[ArgoCD Server]
                end
                subgraph "monitoring namespace"
                    PROM[Prometheus]
                    GRAF[Grafana]
                    AM[AlertManager]
                end
                subgraph "kubecost namespace"
                    KC[Kubecost]
                end
                subgraph "kyverno namespace"
                    KYV[Kyverno Controller]
                end
                subgraph "ingress-nginx namespace"
                    ING[NGINX Ingress]
                end
                subgraph "csi-secrets namespace"
                    CSI[CSI Driver]
                end
            end
        end
        MI[Managed Identity]
        AAD[Azure AD / Entra ID]
    end
    ADO[Azure DevOps Pipeline] -->|OIDC| AAD
    ADO -->|terraform apply| VNet
    ADO -->|docker push| ACR
    ACR -->|image pull| APP
    MI -->|Workload Identity| KV
    CSI -->|mount secrets| APP
    ARGO -->|sync from Git| APP
    PROM -->|scrape /metrics| APP
    PROM -->|alerts| AM
    GRAF -->|query| PROM
    KYV -->|admit/reject| APP
    ING -->|route traffic| APP
    NP -->|allow/deny| APP
```

## Deployment Flow

```mermaid
sequenceDiagram
    participant Dev as Developer
    participant Git as GitHub
    participant ADO as Azure DevOps
    participant TF as Terraform
    participant AKS as AKS Cluster
    participant Argo as ArgoCD

    Dev->>Git: git push (main)
    Git->>ADO: Trigger pipeline
    ADO->>TF: Phase 1 — terraform apply
    TF->>AKS: Provision cluster + ACR + KV
    ADO->>AKS: Phase 3 — Install platform (parallel)
    ADO->>AKS: Phase 4 — Configure policies + secrets
    ADO->>AKS: Phase 5 — Helm deploy app
    ADO->>Argo: Configure Application CRD
    Argo->>Git: Watch for changes
    Argo->>AKS: Auto-sync on Git change
```

## Security Layers

```mermaid
graph LR
    A[Source Code] -->|gitleaks| B[Commit]
    B -->|Trivy + SBOM| C[Container Image]
    C -->|OIDC Auth| D[ACR Push]
    D -->|Kyverno Admission| E[Pod Deploy]
    E -->|NetworkPolicy| F[Runtime]
    F -->|Workload Identity| G[Key Vault Secrets]
```

## Network Topology

```mermaid
graph TB
    Internet -->|External IP| LB[Azure Load Balancer]
    LB --> ING[NGINX Ingress Controller]
    ING -->|port 8000| APP[atlas-platform-app]
    APP -->|UDP/TCP 53| DNS[CoreDNS]
    PROM[Prometheus] -->|port 8000| APP
    APP -.->|BLOCKED| DEFAULT[default namespace]
```

## Secret Management Flow

```mermaid
graph LR
    POD[App Pod] -->|ServiceAccount| WI[Workload Identity]
    WI -->|Federated Credential| AAD[Azure AD]
    AAD -->|Token| KV[Key Vault]
    KV -->|Secrets| CSI[CSI Driver]
    CSI -->|Volume Mount| POD
```

> Render these Mermaid diagrams at [mermaid.live](https://mermaid.live) or paste into GitHub README for auto-rendering.