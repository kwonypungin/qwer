# Claude Code Skills Index

총 109개의 스킬이 자동 실행 조건에 따라 유기적으로 동작합니다.

## MCP 통합 스킬 (11개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **mcp-context7** | 라이브러리/프레임워크 최신 문서 검색, 버전별 API 참조 | 문서 조회 필요 시 |
| **mcp-sequential-thinking** | 복잡한 문제 단계별 분해, 논리적 추론 체인 | 복잡한 추론 필요 시 |
| **mcp-taskmaster** | 복잡한 작업 분해, PRD 기반 태스크 생성, 의존성 관리 | 복잡한 작업 분해 시 |
| **mcp-memory** | 세션 간 정보 유지, 장기 기억, 프로젝트 컨텍스트 관리 | 지속적 기억 필요 시 |
| **mcp-firecrawl** | 웹 스크래핑, URL 콘텐츠 분석, 구조화된 데이터 추출 | 웹 스크래핑 필요 시 |
| **mcp-browser** | 브라우저 자동화, 페이지 상호작용, 스크린샷 | 브라우저 자동화 시 |
| **mcp-filesystem** | 파일/디렉토리 작업, 파일 검색, 권한 관리 | 파일 시스템 작업 시 |
| **mcp-github** | 레포지토리 관리, PR/이슈 작업, Actions 워크플로우 | GitHub 작업 시 |
| **mcp-slack** | 메시지 전송, 채널 관리, 알림, 봇 상호작용 | Slack 연동 시 |
| **mcp-youtube** | 영상 정보 조회, 자막 추출, 채널 분석 | YouTube 분석 시 |
| **mcp-canva** | 디자인 생성, 템플릿 작업, 이미지 편집 | 디자인 작업 시 |

## 코드 분석 스킬 (10개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **code-analyzer** | AST 분석, 패턴 감지, 코드 품질 측정 | 코드 분석 필요 시 |
| **code-complexity** | Cyclomatic, Cognitive 복잡도 측정, 핫스팟 식별 | 복잡도 분석 시 |
| **code-duplicate** | 중복 코드 탐지, 리팩토링 후보 식별 | 중복 탐지 시 |
| **code-smell** | Long Method, Large Class 등 24가지 스멜 감지 | 코드 스멜 분석 시 |
| **code-metrics** | LOC, 함수 수, 의존성 등 메트릭 수집 | 메트릭 분석 시 |
| **code-coverage** | 라인/브랜치/함수 커버리지, 미커버 영역 식별 | 커버리지 분석 시 |
| **code-benchmark** | 함수 실행 시간, 메모리 사용량, 비교 분석 | 성능 벤치마크 시 |
| **code-profiler** | CPU 프로파일, 콜 스택 분석, 병목점 식별 | 프로파일링 시 |
| **code-memory** | 힙 스냅샷, 메모리 누수 탐지, GC 분석 | 메모리 분석 시 |
| **code-bundle** | 번들 크기 분석, 트리쉐이킹, 코드 스플리팅 | 번들 분석 시 |

## 테스트 스킬 (15개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **test-unit** | 단위 테스트 작성, Jest/Vitest 지원 | 단위 테스트 시 |
| **test-integration** | 통합 테스트, 모듈 간 상호작용 검증 | 통합 테스트 시 |
| **test-e2e** | Playwright, Cypress E2E 테스트 | E2E 테스트 시 |
| **test-performance** | 응답 시간, 처리량 측정, 성능 회귀 감지 | 성능 테스트 시 |
| **test-load** | k6, Artillery, Locust 부하 테스트 | 부하 테스트 시 |
| **test-chaos** | 장애 주입, 복원력 테스트, 시스템 안정성 검증 | 카오스 테스트 시 |
| **test-mutation** | 뮤턴트 생성, 테스트 품질 검증 | 뮤테이션 테스트 시 |
| **test-snapshot** | 컴포넌트 출력, API 응답 스냅샷 | 스냅샷 테스트 시 |
| **test-visual** | 스크린샷 비교, UI 변경 감지 | 시각적 회귀 테스트 시 |
| **test-accessibility** | WCAG 준수 검증, axe-core, 스크린 리더 호환성 | 접근성 테스트 시 |
| **test-contract** | Consumer-Driven Contracts, Pact, 서비스 간 계약 검증 | 계약 테스트 시 |
| **test-fuzzing** | 무작위 입력 생성, 엣지 케이스 발견, 크래시 탐지 | 퍼징 테스트 시 |
| **test-regression** | 회귀 테스트 자동화, 변경 영향 분석 | 회귀 테스트 시 |
| **test-smoke** | 핵심 기능 빠른 검증, 배포 전 확인 | 스모크 테스트 시 |
| **test-canary** | 카나리 테스트, 점진적 롤아웃 검증 | 카나리 배포 시 |

## DevOps 스킬 (9개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **devops-ci** | GitHub Actions, GitLab CI, Jenkins 파이프라인 | CI 설정 시 |
| **devops-cd** | 배포 자동화, 롤백 전략, 블루/그린 배포 | CD 설정 시 |
| **devops-docker** | Dockerfile 작성, 멀티스테이지 빌드, 최적화 | 컨테이너화 시 |
| **devops-k8s** | Deployment, Service, Ingress, Helm 차트 | K8s 배포 시 |
| **devops-terraform** | IaC, AWS/GCP/Azure 리소스 관리 | 인프라 프로비저닝 시 |
| **devops-ansible** | 플레이북, 롤, 인벤토리 설정 | 구성 관리 시 |
| **devops-monitoring** | Prometheus, Grafana, Datadog 설정 | 모니터링 설정 시 |
| **devops-logging** | ELK Stack, Loki, Fluentd 설정 | 로깅 설정 시 |
| **devops-gitops** | ArgoCD, Flux, 선언적 인프라 | GitOps 설정 시 |

## 보안 스킬 (7개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **security-scan** | 통합 보안 스캔, OWASP 검사 | 보안 스캔 시 |
| **security-sast** | 정적 분석, 취약점 스캔, 자동 수정 제안 | 정적 분석 시 |
| **security-dependency** | 의존성 취약점 스캔, CVE 확인 | 의존성 검사 시 |
| **security-secrets** | 하드코딩된 자격증명 탐지, Gitleaks | 시크릿 탐지 시 |
| **security-auth** | JWT, OAuth, Session 인증 구현 | 인증 구현 시 |
| **security-penetration** | OWASP ZAP, Burp Suite 자동화 | 침투 테스트 시 |
| **security-compliance** | SOC2, GDPR, HIPAA 준수 검사 | 컴플라이언스 검사 시 |

## 문서화 스킬 (7개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **doc-api** | OpenAPI/Swagger 기반 문서화 | API 문서 작성 시 |
| **doc-readme** | README 자동 생성, 프로젝트 소개 | README 생성 시 |
| **doc-changelog** | Conventional Commits 기반 변경 로그 | 변경 로그 생성 시 |
| **doc-architecture** | 시스템 설계, 컴포넌트 다이어그램, ADR | 아키텍처 문서 시 |
| **doc-runbook** | 운영 런북, 장애 대응, 트러블슈팅 | 런북 작성 시 |
| **doc-onboarding** | 개발 환경 설정, 프로젝트 구조 가이드 | 온보딩 문서 시 |
| **doc-postmortem** | 장애 분석, 타임라인, 재발 방지 대책 | 포스트모템 작성 시 |
| **doc-rfc** | RFC 문서 작성, 기술 제안서 | RFC 작성 시 |

## API 스킬 (5개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **api-designer** | REST/GraphQL API 설계, OpenAPI 스키마 생성 | API 설계 시 |
| **api-client-gen** | TypeScript, Python, Go 클라이언트 생성 | 클라이언트 생성 시 |
| **api-mock-server** | Mock 서버 생성, 테스트용 엔드포인트 | Mock 서버 필요 시 |
| **api-versioning** | API 버전 관리, 마이그레이션 전략 | 버전 관리 시 |
| **api-gateway** | Kong, AWS API Gateway, Nginx 설정 | 게이트웨이 설정 시 |

## 아키텍처 스킬 (5개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **architecture-analyzer** | 아키텍처 분석, 의존성 그래프 | 아키텍처 분석 시 |
| **architecture-diagram** | Mermaid, PlantUML 다이어그램 생성 | 다이어그램 생성 시 |
| **architecture-decision** | ADR 작성, 기술 결정 기록 | 의사결정 기록 시 |
| **architecture-review** | 아키텍처 리뷰, 개선 제안 | 아키텍처 리뷰 시 |
| **architecture-migration** | 모놀리스→마이크로서비스, 레거시 현대화 | 마이그레이션 계획 시 |

## 데이터 스킬 (6개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **data-migration** | 스키마 변경, 데이터 변환, 롤백 전략 | 마이그레이션 시 |
| **data-validation** | 스키마 검증, 데이터 품질 검사 | 데이터 검증 시 |
| **data-pipeline** | ETL/ELT 프로세스, 스트리밍 처리 | 파이프라인 구축 시 |
| **data-schema** | ERD 생성, 정규화, 인덱싱 전략 | 스키마 설계 시 |
| **data-backup** | 자동 백업, 복원 테스트, 재해 복구 | 백업 설정 시 |
| **data-seed** | 테스트 데이터 생성, 팩토리 패턴 | 시드 데이터 생성 시 |
| **data-cache** | Redis, 메모리 캐시, TTL 관리 | 캐싱 설정 시 |

## 프로젝트 스킬 (5개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **project-init** | 프로젝트 초기화, 기술 스택 선택 | 프로젝트 시작 시 |
| **project-scaffold** | 기능별 모듈 생성, CRUD 보일러플레이트 | 스캐폴딩 시 |
| **project-monorepo** | Turborepo, Nx, pnpm workspace 설정 | 모노레포 설정 시 |
| **project-release** | 버전 관리, 릴리즈 노트, npm/Docker 배포 | 릴리즈 시 |
| **project-health** | 의존성 업데이트, 기술 부채, 품질 메트릭 | 프로젝트 점검 시 |

## 유틸리티 스킬 (12개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **util-git** | 브랜치 전략, 머지 정책, 충돌 해결 | Git 워크플로우 시 |
| **util-commit** | 커밋 메시지 작성, Conventional Commits | 커밋 시 |
| **util-pr** | PR 생성, 리뷰 요청, 템플릿 | PR 관리 시 |
| **util-env** | 환경 변수 관리, .env 파일 설정 | 환경 설정 시 |
| **util-cli** | CLI 도구 개발, 인자 파싱, 프롬프트 | CLI 개발 시 |
| **util-npm** | 의존성 분석, 버전 관리, 패키지 배포 | npm 관리 시 |
| **util-debug** | 로그 분석, 스택 트레이스, 브레이크포인트 | 디버깅 시 |
| **util-format** | Prettier, ESLint 자동 포맷 설정 | 포맷팅 시 |
| **util-search** | 파일 검색, 심볼 검색, 참조 추적 | 검색 시 |
| **util-refactor** | 코드 변환, 이름 변경, 추출, 인라인 | 리팩토링 시 |
| **util-diff** | 파일 diff, 디렉토리 비교, 패치 생성 | 비교 시 |
| **util-test-runner** | 테스트 선택적 실행, 병렬 실행 | 테스트 실행 시 |

## AI/ML 스킬 (3개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **ai-prompt** | 프롬프트 엔지니어링, Few-shot, Chain-of-Thought | 프롬프트 작성 시 |
| **ai-agent** | AI 에이전트 설계, 도구 통합 | 에이전트 개발 시 |
| **ai-rag** | RAG 시스템 구축, 벡터 DB, 청킹 전략 | RAG 구현 시 |
| **ml-deployment** | MLflow, BentoML, 모델 서빙 | ML 배포 시 |

## 프론트엔드 스킬 (2개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **frontend-component** | React/Vue 컴포넌트, 스토리북, 접근성 | 컴포넌트 개발 시 |
| **frontend-state** | Redux, Zustand, React Query 상태 관리 | 상태 관리 시 |

## 백엔드 스킬 (3개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **backend-api** | REST API 엔드포인트 구현 | API 구현 시 |
| **backend-queue** | BullMQ, RabbitMQ 작업 큐 | 큐 설정 시 |
| **backend-websocket** | WebSocket 실시간 통신 | 웹소켓 구현 시 |

## 기타 스킬 (7개)

| 스킬 | 설명 | 자동 실행 조건 |
|-----|------|---------------|
| **mobile-react-native** | React Native 모바일 앱 개발 | 모바일 개발 시 |
| **infra-cloud** | AWS, GCP, Azure 리소스 설계 | 클라우드 설계 시 |
| **perf-optimization** | 웹 성능, Core Web Vitals, 번들 최적화 | 성능 최적화 시 |
| **database-postgres** | PostgreSQL 설정, 쿼리 최적화 | DB 작업 시 |
| **auth-oauth** | OAuth 2.0, OIDC, 소셜 로그인 | OAuth 구현 시 |
| **conductor-tdd** | TDD 워크플로우, RED-GREEN-REFACTOR | Conductor 사용 시 |

---

## 자동 실행 원리

모든 스킬은 `autoTrigger` 조건에 따라 자동으로 활성화됩니다:

```yaml
autoTrigger:
  - condition: "특정 작업 상황"
  - condition: "또 다른 트리거 조건"
```

Claude Code가 작업 컨텍스트를 분석하여 적절한 스킬을 자동으로 호출합니다.

## 사용법

1. **자동 실행**: 상황에 맞는 스킬이 자동으로 활성화
2. **명시적 호출**: `/skill-name` 명령어로 직접 호출
3. **조합 사용**: 여러 스킬이 유기적으로 연동

예시:
```
"API 설계해줘" → api-designer + doc-api 자동 활성화
"테스트 작성해줘" → test-unit + code-coverage 자동 활성화
"배포 설정해줘" → devops-ci + devops-docker 자동 활성화
```
