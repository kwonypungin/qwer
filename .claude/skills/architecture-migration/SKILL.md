---
name: architecture-migration
description: "아키텍처 마이그레이션 계획. 모놀리스→마이크로서비스, 레거시 현대화, 점진적 마이그레이션 전략. Use for migration planning, modernization, strangler fig pattern. Keywords: migration, modernization, monolith, microservices, strangler, legacy, refactoring."
---

# Architecture Migration

대규모 아키텍처 마이그레이션을 체계적으로 계획하고 실행합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: migration-planner
    trigger: 마이그레이션 계획 시
    role: 단계별 마이그레이션 전략 수립

  - name: dependency-mapper
    trigger: 의존성 분석 시
    role: 서비스 간 의존성 매핑

  - name: risk-assessor
    trigger: 리스크 평가 시
    role: 마이그레이션 리스크 식별 및 완화 방안
```

## 실행 컨텍스트

### 자동 로드 파일
- 프로젝트 전체 구조
- `conductor/tech-stack.md` - 현재/목표 기술 스택
- `docs/adr/` - 관련 아키텍처 결정

## 마이그레이션 패턴

### 1. Strangler Fig Pattern

```
Phase 1: 신규 시스템 구축
┌─────────────────────────────────────────┐
│                Facade/Proxy              │
├──────────────────┬──────────────────────┤
│   Legacy System  │   New System (10%)   │
│      (90%)       │                      │
└──────────────────┴──────────────────────┘

Phase 2: 점진적 전환
┌─────────────────────────────────────────┐
│                Facade/Proxy              │
├──────────────────┬──────────────────────┤
│   Legacy (50%)   │   New System (50%)   │
└──────────────────┴──────────────────────┘

Phase 3: 완료
┌─────────────────────────────────────────┐
│                Facade/Proxy              │
├──────────────────┬──────────────────────┤
│   Legacy (0%)    │   New System (100%)  │
└──────────────────┴──────────────────────┘
```

### 2. 모놀리스 → 마이크로서비스

```yaml
decomposition:
  strategy: domain-driven

  boundedContexts:
    - name: User
      entities: [User, Profile, Preferences]
      services: [AuthService, UserService]
      database: user-db

    - name: Order
      entities: [Order, OrderItem, Payment]
      services: [OrderService, PaymentService]
      database: order-db

    - name: Product
      entities: [Product, Category, Inventory]
      services: [ProductService, InventoryService]
      database: product-db

  phases:
    - phase: 1
      name: 공유 데이터베이스 분리
      duration: 4 weeks
      risk: medium
      deliverables:
        - 스키마 분리
        - 데이터 동기화 설정

    - phase: 2
      name: User 서비스 추출
      duration: 3 weeks
      risk: low
      deliverables:
        - User 마이크로서비스
        - API Gateway 라우팅

    - phase: 3
      name: Order 서비스 추출
      duration: 4 weeks
      risk: high
      deliverables:
        - Order 마이크로서비스
        - 이벤트 기반 통신
```

### 3. 데이터베이스 마이그레이션

```yaml
databaseMigration:
  source:
    type: MySQL 5.7
    size: 500GB

  target:
    type: PostgreSQL 15
    features: [JSONB, Full-text search]

  strategy: dual-write

  phases:
    - phase: 1
      name: 스키마 변환
      tasks:
        - MySQL → PostgreSQL 스키마 변환
        - 데이터 타입 매핑
        - 인덱스 재설계

    - phase: 2
      name: 데이터 동기화
      tasks:
        - 초기 데이터 복제
        - CDC (Change Data Capture) 설정
        - 일관성 검증

    - phase: 3
      name: 읽기 전환
      tasks:
        - 읽기 트래픽 PostgreSQL로 전환
        - 성능 모니터링
        - 롤백 준비

    - phase: 4
      name: 쓰기 전환
      tasks:
        - 쓰기 트래픽 전환
        - Dual-write 종료
        - MySQL 폐기
```

### 4. 기술 스택 현대화

```yaml
modernization:
  frontend:
    from: jQuery + PHP Templates
    to: React + TypeScript
    strategy: component-by-component
    duration: 12 weeks

  backend:
    from: PHP 7 + Laravel
    to: Node.js + NestJS
    strategy: api-first
    duration: 16 weeks

  infrastructure:
    from: On-premise VMs
    to: Kubernetes on AWS
    strategy: lift-and-shift then optimize
    duration: 8 weeks
```

## 마이그레이션 계획 템플릿

```markdown
# 마이그레이션 계획: [프로젝트명]

## 개요

**목표**: 모놀리스에서 마이크로서비스로 전환
**기간**: 6개월
**팀 규모**: 8명

## 현재 상태

- 아키텍처: 모놀리스
- 기술 스택: Node.js, MySQL, Redis
- 코드 규모: 150K LOC
- 일일 요청: 1M

## 목표 상태

- 아키텍처: 마이크로서비스
- 기술 스택: Node.js/Go, PostgreSQL, Redis, Kafka
- 서비스 수: 6개
- 예상 처리량: 5M 요청/일

## 단계별 계획

### Phase 1: 기반 구축 (Week 1-4)
- [ ] API Gateway 구축
- [ ] 서비스 메시 설정
- [ ] CI/CD 파이프라인 구축
- [ ] 모니터링 설정

### Phase 2: User 서비스 분리 (Week 5-8)
- [ ] User 도메인 경계 정의
- [ ] 데이터베이스 분리
- [ ] API 마이그레이션
- [ ] 테스트 및 검증

### Phase 3: Order 서비스 분리 (Week 9-14)
...

## 리스크 관리

| 리스크 | 확률 | 영향 | 완화 방안 |
|--------|------|------|----------|
| 데이터 불일치 | 중 | 높음 | 이중 쓰기 + 검증 |
| 성능 저하 | 낮음 | 중 | 부하 테스트 |
| 롤백 불가 | 낮음 | 높음 | 단계별 체크포인트 |

## 롤백 전략

각 단계별 롤백 포인트 정의
- Git 태그: migration-phase-N-start
- DB 스냅샷: 단계 시작 전
- 기능 플래그: 즉시 롤백 가능
```

## 출력 형식

```
🚀 마이그레이션 계획 수립 완료

프로젝트: 모놀리스 → 마이크로서비스

현재 상태:
- 아키텍처: 모놀리스
- 코드: 150K LOC
- 의존성: 45개 모듈

목표 상태:
- 서비스: 6개
- 예상 기간: 24주

단계:
1. [4주] 기반 구축
2. [4주] User 서비스 분리
3. [6주] Order 서비스 분리
4. [6주] Product 서비스 분리
5. [4주] 정리 및 폐기

리스크:
- High: 1건
- Medium: 3건
- Low: 5건

생성된 파일:
- docs/migration/plan.md
- docs/migration/timeline.md
- docs/migration/risks.md
- docs/migration/rollback.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/migration/*.md",
        "command": "echo 'Migration plan updated'"
      }
    ]
  }
}
```

## 관련 명령어

- `/architecture-analyzer` - 현재 아키텍처 분석
- `/architecture-decision` - ADR 작성
- `/data-migration` - 데이터 마이그레이션
