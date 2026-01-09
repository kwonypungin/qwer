---
name: doc-runbook
description: "운영 런북 작성. 장애 대응, 배포 절차, 모니터링 가이드, 트러블슈팅 문서. Use for runbook documentation. Keywords: runbook, operations, incident, troubleshooting, playbook."
---

# Runbook Generator

운영 팀을 위한 런북과 플레이북을 작성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: incident-analyst
    trigger: 인시던트 분석 시
    role: 과거 인시던트 패턴 분석

  - name: procedure-writer
    trigger: 절차 작성 시
    role: 단계별 운영 절차 작성

  - name: checklist-builder
    trigger: 체크리스트 생성 시
    role: 검증 체크리스트 생성
```

## 런북 템플릿

```markdown
# [Service Name] Runbook

## Overview

서비스 개요 및 아키텍처 요약

## Quick Reference

| Item | Value |
|------|-------|
| Service URL | https://api.example.com |
| Dashboard | [Grafana Link] |
| Logs | [Kibana Link] |
| On-call | #ops-oncall |
| Escalation | ops-lead@example.com |

## Health Checks

### Endpoints

| Endpoint | Expected | Interval |
|----------|----------|----------|
| /health | 200 OK | 30s |
| /health/live | 200 OK | 10s |
| /health/ready | 200 OK | 30s |

### Verification Commands

\`\`\`bash
# Health check
curl -s https://api.example.com/health | jq .

# Kubernetes pods
kubectl get pods -n production -l app=my-service

# Recent logs
kubectl logs -n production -l app=my-service --tail=100
\`\`\`

## Common Issues

### Issue: High CPU Usage

**Symptoms:**
- CPU usage > 80% for 5+ minutes
- Increased response latency
- Alert: `HighCPUUsage` firing

**Diagnosis:**
\`\`\`bash
# Check CPU usage
kubectl top pods -n production -l app=my-service

# Check for stuck processes
kubectl exec -it <pod> -- top -bn1 | head -20
\`\`\`

**Resolution:**
1. Check for traffic spike in Grafana
2. If legitimate traffic, scale horizontally:
   \`\`\`bash
   kubectl scale deployment my-service -n production --replicas=5
   \`\`\`
3. If not traffic-related, check for:
   - Memory leaks
   - Infinite loops
   - Heavy queries

### Issue: Database Connection Errors

**Symptoms:**
- Error: "connection refused" or "too many connections"
- Alert: `DatabaseConnectionError` firing

**Diagnosis:**
\`\`\`bash
# Check DB connections
kubectl exec -it <postgres-pod> -- psql -c "SELECT count(*) FROM pg_stat_activity;"

# Check connection pool
kubectl logs <app-pod> | grep -i "connection"
\`\`\`

**Resolution:**
1. Check if DB is healthy
2. Restart connection pool:
   \`\`\`bash
   kubectl rollout restart deployment/my-service -n production
   \`\`\`
3. If persistent, increase max_connections or scale read replicas

### Issue: Memory Leak

**Symptoms:**
- Gradual memory increase
- OOMKilled pods
- Alert: `HighMemoryUsage` firing

**Diagnosis:**
\`\`\`bash
# Memory usage over time
kubectl top pods -n production --sort-by=memory

# Check for OOMKilled
kubectl get pods -n production -o json | jq '.items[].status.containerStatuses[].lastState'
\`\`\`

**Resolution:**
1. Generate heap dump (if applicable)
2. Rolling restart:
   \`\`\`bash
   kubectl rollout restart deployment/my-service -n production
   \`\`\`
3. File bug ticket for memory leak investigation

## Deployment Procedures

### Standard Deployment

**Pre-deployment Checklist:**
- [ ] All tests passing
- [ ] Code review approved
- [ ] Staging deployment verified
- [ ] Rollback plan ready
- [ ] On-call notified

**Deployment Steps:**
1. Announce deployment in #ops
2. Deploy via ArgoCD:
   \`\`\`bash
   argocd app sync my-service
   \`\`\`
3. Monitor deployment:
   \`\`\`bash
   kubectl rollout status deployment/my-service -n production
   \`\`\`
4. Verify health checks
5. Monitor error rates for 15 minutes

**Rollback:**
\`\`\`bash
kubectl rollout undo deployment/my-service -n production
\`\`\`

### Hotfix Deployment

For critical fixes only:
1. Create hotfix branch from main
2. Get expedited review (min 1 approval)
3. Deploy directly to production
4. Monitor closely for 30 minutes
5. Backport to develop branch

## Scaling Procedures

### Horizontal Scaling

\`\`\`bash
# Scale up
kubectl scale deployment my-service -n production --replicas=10

# Verify
kubectl get pods -n production -l app=my-service
\`\`\`

### Vertical Scaling

1. Update deployment resources in GitOps repo
2. Apply via ArgoCD
3. Pods will restart with new resources

## Backup & Recovery

### Database Backup

**Manual backup:**
\`\`\`bash
pg_dump -h $DB_HOST -U $DB_USER -d mydb > backup.sql
\`\`\`

**Restore from backup:**
\`\`\`bash
psql -h $DB_HOST -U $DB_USER -d mydb < backup.sql
\`\`\`

### Redis Backup

**Export:**
\`\`\`bash
redis-cli BGSAVE
\`\`\`

## Escalation Path

| Level | Contact | When |
|-------|---------|------|
| L1 | On-call engineer | First response |
| L2 | Team lead | 30 min no resolution |
| L3 | Engineering manager | Critical/P0 |
| L4 | VP Engineering | Major outage |

## Post-Incident

After resolving any incident:
1. Update incident ticket
2. Create post-mortem draft
3. Schedule post-mortem review
4. Update runbook if needed
```

## 출력 형식

```
📋 런북 생성 완료

생성된 문서:
- docs/runbook/README.md
- docs/runbook/common-issues.md
- docs/runbook/deployment.md
- docs/runbook/scaling.md
- docs/runbook/backup-recovery.md

커버된 시나리오:
- High CPU (진단 + 해결)
- Database 연결 오류
- Memory Leak
- 배포 절차
- 롤백 절차
- 스케일링

Quick Reference:
✅ 서비스 URL
✅ 대시보드 링크
✅ 로그 접근
✅ 에스컬레이션 경로
```

## 관련 명령어

- `/doc-postmortem` - 포스트모템 작성
- `/doc-sop` - SOP 문서
- `/devops-monitoring` - 모니터링 설정
