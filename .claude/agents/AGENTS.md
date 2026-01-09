# Agents Index

100개의 자동 실행 에이전트 목록 (모든 에이전트는 Opus 4.5 모델 사용)

## 자동 실행 규칙

모든 에이전트는 `autoTrigger` 조건에 따라 자동으로 백그라운드에서 실행됩니다.

---

## 1. Conductor TDD (8개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `test-writer` | TDD RED 테스트 생성 | RED 태스크 시작 시 |
| `code-reviewer` | TDD 코드 리뷰 | GREEN 코드 작성 후 |
| `security-auditor` | 보안 감사 | Quality Gate 검증 시 |
| `refactor-advisor` | REFACTOR 조언 | REFACTOR 태스크 시 |
| `git-assistant` | Git 워크플로우 | 커밋 준비 시 |
| `doc-generator` | 문서 생성 | Phase 완료 시 |
| `spec-analyzer` | 스펙 분석 | 새 트랙 생성 시 |
| `plan-optimizer` | 계획 최적화 | plan.md 생성 후 |

## 2. 코드 품질 & 분석 (8개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `complexity-analyzer` | 순환/인지 복잡도 분석 | 코드 리뷰 시 |
| `dead-code-detector` | 미사용 코드 탐지 | 리팩토링 시 |
| `code-smell-detector` | 코드 스멜 탐지 | 코드 리뷰 시 |
| `dependency-analyzer` | 의존성 분석 | package.json 변경 시 |
| `performance-profiler` | 성능 프로파일링 | 성능 이슈 시 |
| `memory-analyzer` | 메모리 분석 | 메모리 이슈 시 |
| `bundle-analyzer` | 번들 크기 분석 | 빌드 후 |
| `tech-debt-tracker` | 기술 부채 추적 | 스프린트 계획 시 |

## 3. 테스트 자동화 (9개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `unit-test-generator` | 단위 테스트 생성 | 새 함수 생성 시 |
| `integration-test-writer` | 통합 테스트 작성 | API 추가 시 |
| `e2e-test-writer` | E2E 테스트 작성 | UI 기능 완료 시 |
| `snapshot-test-manager` | 스냅샷 테스트 관리 | 컴포넌트 변경 시 |
| `mutation-tester` | 뮤테이션 테스트 | 테스트 품질 검증 시 |
| `load-test-writer` | 부하 테스트 작성 | 성능 요구사항 시 |
| `api-test-writer` | API 테스트 작성 | API 엔드포인트 추가 시 |
| `coverage-analyzer` | 커버리지 분석 | 테스트 실행 후 |
| `test-data-generator` | 테스트 데이터 생성 | 테스트 작성 시 |

## 4. 보안 (9개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `sast-scanner` | 정적 보안 분석 | 커밋 전 |
| `dependency-scanner` | 의존성 취약점 스캔 | 의존성 설치 시 |
| `secrets-detector` | 시크릿 탐지 | 커밋 전 |
| `owasp-checker` | OWASP Top 10 검사 | 웹 API 구현 시 |
| `penetration-advisor` | 침투 테스트 조언 | 보안 테스트 계획 시 |
| `auth-auditor` | 인증/인가 감사 | 인증 로직 변경 시 |
| `crypto-auditor` | 암호화 감사 | 암호화 코드 시 |
| `api-security-checker` | API 보안 검사 | API 엔드포인트 추가 시 |
| `compliance-checker` | 컴플라이언스 검사 | 개인정보 처리 시 |

## 5. DevOps/CI-CD (10개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `ci-pipeline-builder` | CI 파이프라인 구축 | 새 프로젝트 시 |
| `cd-deployer` | CD 배포 자동화 | 배포 파이프라인 시 |
| `docker-optimizer` | Docker 최적화 | Dockerfile 작성 시 |
| `k8s-configurator` | Kubernetes 설정 | K8s 배포 시 |
| `terraform-writer` | Terraform IaC | 인프라 프로비저닝 시 |
| `ansible-writer` | Ansible 플레이북 | 서버 설정 시 |
| `github-actions-builder` | GitHub Actions | 워크플로우 필요 시 |
| `monitoring-setup` | 모니터링 설정 | 모니터링 구성 시 |
| `logging-configurator` | 로깅 시스템 구성 | 로깅 설정 시 |
| `gitops-configurator` | GitOps 구성 | GitOps 설정 시 |

## 6. 문서화 (9개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `api-doc-writer` | API 문서 작성 | API 변경 시 |
| `readme-generator` | README 생성 | 새 프로젝트 시 |
| `changelog-generator` | CHANGELOG 생성 | 릴리즈 준비 시 |
| `adr-writer` | ADR 작성 | 아키텍처 결정 시 |
| `runbook-writer` | 운영 런북 작성 | 운영 문서 필요 시 |
| `onboarding-guide-writer` | 온보딩 가이드 | 새 팀원 합류 시 |
| `code-comment-writer` | 코드 주석 작성 | 미문서화 함수 시 |
| `diagram-generator` | 다이어그램 생성 | 아키텍처 문서화 시 |
| `postmortem-writer` | 포스트모템 작성 | 장애 발생 후 |

## 7. API & 백엔드 (10개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `api-designer` | API 설계 | 새 API 설계 시 |
| `rest-api-builder` | REST API 구축 | REST 구현 시 |
| `graphql-builder` | GraphQL 구축 | GraphQL 구현 시 |
| `grpc-builder` | gRPC 서비스 구축 | gRPC 구현 시 |
| `database-designer` | DB 설계 | 데이터 모델링 시 |
| `migration-writer` | DB 마이그레이션 | 스키마 변경 시 |
| `queue-configurator` | 메시지 큐 설정 | 비동기 처리 시 |
| `cache-optimizer` | 캐싱 최적화 | 성능 최적화 시 |
| `orm-configurator` | ORM 설정 | ORM 설정 시 |
| `api-gateway-configurator` | API Gateway | 마이크로서비스 시 |

## 8. 프론트엔드 (10개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `component-builder` | UI 컴포넌트 구축 | 컴포넌트 생성 시 |
| `state-manager` | 상태 관리 구현 | 상태 관리 필요 시 |
| `style-architect` | 스타일 아키텍처 | 스타일링 설정 시 |
| `accessibility-auditor` | 접근성 감사 | UI 완료 시 |
| `responsive-designer` | 반응형 디자인 | 레이아웃 구현 시 |
| `animation-builder` | 애니메이션 구현 | 애니메이션 필요 시 |
| `form-builder` | 폼 구현 | 폼 구현 시 |
| `i18n-configurator` | 국제화 설정 | 다국어 지원 시 |
| `seo-optimizer` | SEO 최적화 | 페이지 SEO 시 |
| `pwa-builder` | PWA 구축 | PWA 구현 시 |

## 9. 데이터 & AI/ML (10개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `data-pipeline-builder` | 데이터 파이프라인 | 데이터 처리 시 |
| `etl-designer` | ETL 프로세스 설계 | 데이터 변환 시 |
| `ml-model-trainer` | ML 모델 훈련 | 모델 학습 시 |
| `prompt-engineer` | 프롬프트 엔지니어링 | LLM 통합 시 |
| `vector-db-configurator` | 벡터 DB 설정 | 벡터 검색 시 |
| `rag-builder` | RAG 시스템 구축 | RAG 구현 시 |
| `data-validator` | 데이터 검증 | 데이터 입력 시 |
| `analytics-builder` | 분석 시스템 구축 | 대시보드 필요 시 |
| `feature-store-manager` | 피처 스토어 관리 | ML 피처 관리 시 |
| `model-deployer` | ML 모델 배포 | 모델 배포 시 |

## 10. 인프라 & 클라우드 (10개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `aws-architect` | AWS 아키텍처 | AWS 설계 시 |
| `gcp-architect` | GCP 아키텍처 | GCP 설계 시 |
| `azure-architect` | Azure 아키텍처 | Azure 설계 시 |
| `serverless-builder` | 서버리스 구축 | 서버리스 구현 시 |
| `cdn-configurator` | CDN 설정 | 정적 자산 배포 시 |
| `backup-strategist` | 백업 전략 수립 | 백업 정책 시 |
| `cost-optimizer` | 비용 최적화 | 비용 분석 시 |
| `network-designer` | 네트워크 설계 | VPC 설정 시 |
| `disaster-recovery-planner` | DR 계획 | 재해 복구 계획 시 |

## 11. 유틸리티 & 프로젝트 관리 (7개)

| Agent | Description | Auto Trigger |
|-------|-------------|--------------|
| `task-breakdown-agent` | 태스크 분해 | 복잡한 태스크 시 |
| `conflict-resolver` | 충돌 해결 | 머지 충돌 시 |
| `version-manager` | 버전 관리 | 릴리즈 준비 시 |
| `release-manager` | 릴리즈 관리 | 릴리즈 시작 시 |
| `scaffold-generator` | 코드 스캐폴딩 | 새 모듈 생성 시 |
| `config-manager` | 설정 관리 | 환경 설정 시 |
| `code-formatter` | 코드 포맷팅 | 코드 스타일 검사 시 |
| `dependency-updater` | 의존성 업데이트 | 업데이트 필요 시 |

---

## 사용법

에이전트는 조건에 따라 자동 실행되며, 수동으로도 호출 가능합니다:

```bash
# Task 도구로 에이전트 호출
Task(subagent_type: "complexity-analyzer", prompt: "분석 요청")
```

## 설정 구조

```yaml
---
name: agent-name
description: 설명
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "자동 실행 조건"
runInBackground: true
---
```
