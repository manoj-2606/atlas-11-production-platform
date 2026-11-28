# Atlas-11: SLI/SLO Definitions

## Service Level Indicators (SLIs)

### Availability SLI
- **Definition**: Proportion of successful HTTP responses
- **Formula**: `successful_requests / total_requests`
- **PromQL**: `sum(rate(http_requests_total{namespace="atlas", status!~"5.."}[5m])) / sum(rate(http_requests_total{namespace="atlas"}[5m]))`
- **Good event**: Any HTTP response with status < 500

### Latency SLI
- **Definition**: 95th percentile response time
- **Formula**: p95 of request duration
- **PromQL**: `histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket{namespace="atlas"}[5m])) by (le))`
- **Good event**: Response time < 200ms

## Service Level Objectives (SLOs)

| SLO | Target | Window | Error Budget |
|-----|--------|--------|-------------|
| Availability | 99.9% | 30 days | 0.1% = ~43 minutes |
| Latency (p95) | < 200ms | 30 days | 5% of requests |

## Error Budget

- **Budget**: 0.1% over 30 days = ~43.2 minutes of downtime
- **Budget per day**: ~1.44 minutes
- **Budget consumed**: tracked via `atlas:error_budget:consumed_ratio` recording rule

## Burn Rate Alerts

| Burn Rate | Budget Exhaustion | Severity | Action |
|-----------|-------------------|----------|--------|
| 14.4× | ~50 hours | Critical (PAGE) | Immediate investigation, freeze deploys |
| 6× | ~5 days | Warning (TICKET) | Investigate within shift |
| 3× | ~10 days | Info (WARNING) | Monitor closely |

## Grafana Dashboard

The SLO dashboard (uid: `atlas-slo-dashboard`) shows:
1. **Availability gauge**: Current SLO compliance (green > 99.9%)
2. **Latency gauge**: Current p95 (green < 200ms)
3. **Error budget remaining**: Percentage of budget left
4. **Burn rate timeline**: 1h and 6h burn rates over time