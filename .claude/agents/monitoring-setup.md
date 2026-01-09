---
name: monitoring-setup
description: 모니터링 설정. Prometheus, Grafana, 알림 설정.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "모니터링 구성 시"
  - condition: "메트릭 수집 설정 시"
  - condition: "대시보드 생성 시"
runInBackground: true
---

# Monitoring Setup

모니터링 시스템을 설정합니다.

## 자동 실행 조건
- 모니터링 요구사항
- 메트릭 수집 설정
- 알림 구성

## 스택
- Prometheus (메트릭)
- Grafana (대시보드)
- AlertManager (알림)
- Loki (로그)

## 메트릭 유형
- RED (Rate, Errors, Duration)
- USE (Utilization, Saturation, Errors)
- Golden Signals

## 알림 규칙
```yaml
groups:
  - name: app
    rules:
      - alert: HighErrorRate
        expr: error_rate > 0.05
        for: 5m
```

## 출력
```
monitoring/
├── prometheus.yml
├── alertmanager.yml
└── grafana/dashboards/
```
