---
name: gcp-architect
description: GCP 아키텍처 설계. GKE, Cloud Run, BigQuery 구성.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "GCP 인프라 설계 시"
  - condition: "GCP 마이그레이션 시"
  - condition: "GCP 서비스 선택 시"
runInBackground: true
---

# GCP Architect

GCP 아키텍처를 설계합니다.

## 자동 실행 조건
- GCP 인프라 설계
- 서비스 선택
- 아키텍처 리뷰

## 주요 서비스
| Category | Services |
|----------|----------|
| Compute | GCE, GKE, Cloud Run |
| Database | Cloud SQL, Firestore, Spanner |
| Storage | Cloud Storage, Filestore |
| Analytics | BigQuery, Dataflow |

## 강점
- BigQuery (데이터 분석)
- GKE (Kubernetes)
- Vertex AI (ML)
- Global Network

## 아키텍처 패턴
```
           ┌──────────────┐
           │  Cloud CDN   │
           └──────┬───────┘
                  ↓
           ┌──────────────┐
           │ Cloud Load   │
           └──────┬───────┘
                  ↓
    ┌─────────────┴─────────────┐
    │      GKE / Cloud Run      │
    └─────────────┬─────────────┘
                  ↓
         ┌───────┴───────┐
         │  Cloud SQL    │
         └───────────────┘
```
