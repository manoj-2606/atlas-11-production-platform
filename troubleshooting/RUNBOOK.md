# Atlas-11: Incident Response Runbook

## Incident Response Flow

```
Alert Received → Triage (severity) → Investigate → Mitigate → Resolve → Postmortem
```

## Severity Classification

| Severity | Criteria | Response Time |
|----------|----------|---------------|
| P1 — Critical | Service down, data loss risk | Immediate (< 15 min) |
| P2 — High | Degraded performance, partial outage | < 30 min |
| P3 — Medium | Non-critical component failure | < 2 hours |
| P4 — Low | Cosmetic, non-impacting | Next business day |

---

## Per-Alert Playbooks

### HighErrorRate (> 5% 5xx responses)
1. **Triage**: Check Grafana error rate panel — sudden spike or gradual?
2. **Investigate**:
   - Check recent deployments: `kubectl rollout history deployment/atlas-platform-app -n atlas`
   - Check pod logs: `kubectl logs -l app=atlas-platform-app -n atlas --tail=100`
   - Check dependencies: DNS, secrets, external APIs
3. **Mitigate**: If correlated with deploy → rollback: `kubectl rollout undo deployment/atlas-platform-app -n atlas`
4. **Resolve**: Fix root cause, deploy fix, verify error rate returns to baseline
5. **Postmortem**: Document timeline, root cause, fix, preventive measures

### HighLatency (p95 > 200ms)
1. **Triage**: Check Grafana latency panel — which endpoints?
2. **Investigate**:
   - Check resource usage: `kubectl top pods -n atlas`
   - Check HPA: `kubectl get hpa -n atlas` — is it scaling?
   - Check node capacity: `kubectl top nodes`
3. **Mitigate**: Scale manually if HPA is slow: `kubectl scale deployment/atlas-platform-app -n atlas --replicas=3`
4. **Resolve**: Identify bottleneck, optimize, adjust resource limits

### PodRestarts (> 3 in 1 hour)
1. **Triage**: Which pod? OOMKilled or CrashLoopBackOff?
2. **Investigate**:
   - `kubectl describe pod <pod> -n atlas` — check last state
   - If OOMKilled: increase memory limits
   - If CrashLoop: check logs for crash reason
3. **Mitigate**: Restart deployment if stuck: `kubectl rollout restart deployment/atlas-platform-app -n atlas`

### ErrorBudgetBurn (SLO violation)
1. **14.4× burn**: PAGE — budget exhausts in hours
   - Freeze all deployments
   - Full team investigation
2. **6× burn**: TICKET — budget exhausts in days
   - Investigate within shift
   - Consider slowing deploy cadence
3. **3× burn**: WARNING — budget declining
   - Monitor closely
   - Review recent changes