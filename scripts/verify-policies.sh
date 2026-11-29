#!/bin/bash
# Atlas-11: Verify Kyverno policies — test compliant + non-compliant
set -euo pipefail

echo "##[section]Atlas-11 — Verify Kyverno Policies"

export ARM_USE_OIDC=true
export ARM_CLIENT_ID=$servicePrincipalId
export ARM_TENANT_ID=$tenantId

RG_NAME="$1"
AKS_NAME="$2"

az aks get-credentials --resource-group "$RG_NAME" --name "$AKS_NAME" --overwrite-existing

echo "##[group]Active Policies"
kubectl get validatingpolicies.policies.kyverno.io
echo "##[endgroup]"

echo "##[group]Test: Non-compliant deploy (should FAIL)"
# Try deploying with :latest tag — should be blocked
cat <<'NONCOMPLIANT' | kubectl apply -f - 2>&1 && echo "❌ Policy NOT enforcing" || echo "✅ Correctly blocked"
apiVersion: v1
kind: Pod
metadata:
  name: test-noncompliant
  namespace: atlas
  labels:
    app: test
    team: test
    env: test
    cost-center: test
spec:
  containers:
    - name: test
      image: nginx:latest
      resources:
        limits:
          cpu: 100m
          memory: 128Mi
NONCOMPLIANT
echo "##[endgroup]"

echo "##[group]Test: Compliant deploy (should PASS)"
cat <<'COMPLIANT' | kubectl apply -f - 2>&1 && echo "✅ Compliant pod created" || echo "❌ Unexpected failure"
apiVersion: v1
kind: Pod
metadata:
  name: test-compliant
  namespace: atlas
  labels:
    app: test-compliant
    team: platform
    env: dev
    cost-center: atlas-learning
spec:
  automountServiceAccountToken: false
  containers:
    - name: test
      image: nginx:1.25
      resources:
        limits:
          cpu: 100m
          memory: 128Mi
COMPLIANT
echo "##[endgroup]"

echo "##[group]Cleanup test pods"
kubectl delete pod test-compliant -n atlas --ignore-not-found
echo "##[endgroup]"

echo "✅ Policy verification complete"