# Atlas-11: Troubleshooting Guide

## Common Issues + Resolution

### 1. Pod Stuck in Pending
**Symptoms**: `kubectl get pods` shows Pending state
**Causes**: Insufficient node capacity, resource requests too high
**Fix**:
```bash
kubectl describe pod <pod-name> -n atlas  # Check Events section
kubectl top nodes                          # Check node capacity
# If nodes full: reduce resource requests or scale node pool
```

### 2. CrashLoopBackOff
**Symptoms**: Pod keeps restarting
**Causes**: App crash, failed readiness probe, missing config/secrets
**Fix**:
```bash
kubectl logs <pod-name> -n atlas --previous  # Check crash logs
kubectl describe pod <pod-name> -n atlas     # Check probe config
# Common: image tag wrong, secret not mounted, port mismatch
```

### 3. ImagePullBackOff
**Symptoms**: Container can't pull image
**Causes**: Wrong image name, ACR auth failed, image doesn't exist
**Fix**:
```bash
kubectl describe pod <pod-name> -n atlas     # Check image name
az acr repository list --name <acr>          # Verify image exists
# Check AKS → ACR role assignment (AcrPull)
```

### 4. NetworkPolicy Blocking Traffic
**Symptoms**: Connection timeouts between namespaces
**Causes**: Missing NetworkPolicy allow rule
**Fix**:
```bash
kubectl get networkpolicies -n atlas
# Verify namespace labels match policy selectors:
kubectl get namespace <ns> --show-labels
# Test connectivity:
kubectl run test --rm -i --restart=Never -n <source-ns> --image=curlimages/curl -- curl -v http://<svc>.<target-ns>
```

### 5. Secret Not Mounted
**Symptoms**: Pod can't read /mnt/secrets/*
**Causes**: CSI driver not installed, SecretProviderClass wrong, Workload Identity misconfigured
**Fix**:
```bash
kubectl get pods -n csi-secrets              # CSI driver running?
kubectl get secretproviderclass -n atlas     # SPC exists?
kubectl describe pod <pod> -n atlas          # Volume mount events?
# Verify: Federated Identity Credential subject matches SA name
```

### 6. Prometheus Not Scraping App
**Symptoms**: No metrics in Grafana for atlas namespace
**Causes**: ServiceMonitor labels don't match, NetworkPolicy blocking
**Fix**:
```bash
kubectl get servicemonitors -n atlas
# Check release label matches Prometheus serviceMonitorSelector
# Verify allow-monitoring NetworkPolicy exists
```

### 7. ArgoCD OutOfSync
**Symptoms**: ArgoCD shows OutOfSync or Degraded
**Causes**: Helm values mismatch, RBAC, AppProject restrictions
**Fix**:
```bash
kubectl get applications -n argocd
kubectl describe application atlas-platform-app -n argocd  # Check sync errors
# Manual sync: argocd app sync atlas-platform-app
```

### 8. Kyverno Blocking Deploy
**Symptoms**: kubectl apply rejected with policy violation
**Causes**: Missing labels, latest tag, no resource limits, privileged
**Fix**:
```bash
kubectl get policyreports -A                 # Check violations
# Fix the manifest to comply with the policy
# If testing: use a compliant test manifest
```

### 9. Ingress No External IP
**Symptoms**: LoadBalancer service stuck in Pending
**Causes**: Azure quota, NSG blocking, subnet exhausted
**Fix**:
```bash
kubectl get svc -n ingress-nginx
kubectl describe svc ingress-nginx-controller -n ingress-nginx  # Events
# Check Azure quota: az vm list-usage --location centralindia
```

### 10. Terraform State Locked
**Symptoms**: "Error acquiring the state lock"
**Causes**: Previous pipeline failed mid-apply
**Fix**:
```bash
# Check lock:
az storage blob show --account-name atlastfstate2606 --container-name tfstate --name atlas-11.tfstate
# Force unlock (use with caution):
terraform force-unlock <lock-id>
```