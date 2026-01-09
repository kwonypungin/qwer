---
name: architecture-review
description: "아키텍처 리뷰 수행. 설계 원칙 준수 검증, 스케일링 분석, 기술 부채 평가. Use for architecture review, design principles, scalability analysis. Keywords: review, principles, solid, scalability, technical-debt, patterns, anti-patterns."
---

# Architecture Review

아키텍처 설계를 체계적으로 리뷰하고 개선점을 도출합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: principle-validator
    trigger: 설계 원칙 검증 시
    role: SOLID, DRY, KISS 등 원칙 준수 검증

  - name: scalability-analyzer
    trigger: 확장성 분석 시
    role: 수평/수직 확장, 병목점 분석

  - name: debt-assessor
    trigger: 기술 부채 평가 시
    role: 기술 부채 식별 및 우선순위화
```

## 실행 컨텍스트

### 자동 로드 파일
- 프로젝트 전체 구조
- `conductor/tech-stack.md` - 기술 스택
- `docs/adr/` - 아키텍처 결정 기록

## 리뷰 체크리스트

### 1. 설계 원칙

```yaml
SOLID:
  - name: Single Responsibility
    check: 각 모듈/클래스가 단일 책임을 가지는가?
    violations: []

  - name: Open/Closed
    check: 확장에는 열려있고 수정에는 닫혀있는가?
    violations: []

  - name: Liskov Substitution
    check: 서브타입이 기본 타입을 대체 가능한가?
    violations: []

  - name: Interface Segregation
    check: 인터페이스가 클라이언트별로 분리되었는가?
    violations: []

  - name: Dependency Inversion
    check: 고수준 모듈이 저수준 모듈에 의존하지 않는가?
    violations: []

Other:
  - name: DRY (Don't Repeat Yourself)
    check: 중복 코드가 없는가?
    violations: []

  - name: KISS (Keep It Simple)
    check: 불필요하게 복잡하지 않은가?
    violations: []

  - name: YAGNI (You Ain't Gonna Need It)
    check: 필요 없는 기능이 구현되지 않았는가?
    violations: []
```

### 2. 확장성 분석

```yaml
scalability:
  horizontal:
    stateless: true/false
    sharedNothing: true/false
    loadBalancing: available/not-available

  vertical:
    cpuBound: []
    memoryBound: []
    ioBound: []

  bottlenecks:
    - location: Database connections
      severity: high
      suggestion: Connection pooling 도입

    - location: File upload processing
      severity: medium
      suggestion: 비동기 처리로 전환

  estimatedCapacity:
    currentRPS: 100
    maxRPS: 500
    limitingFactor: Database
```

### 3. 기술 부채 평가

```yaml
technicalDebt:
  categories:
    - name: Code Debt
      items:
        - description: Legacy utility functions
          effort: 2 days
          impact: low
          priority: P3

    - name: Architecture Debt
      items:
        - description: Monolith coupling
          effort: 2 weeks
          impact: high
          priority: P1

    - name: Test Debt
      items:
        - description: Missing integration tests
          effort: 1 week
          impact: medium
          priority: P2

    - name: Documentation Debt
      items:
        - description: Outdated API docs
          effort: 3 days
          impact: medium
          priority: P2

  totalEffort: 4 weeks
  interestRate: ~10% velocity reduction
```

### 4. 패턴 vs 안티패턴

```yaml
patterns:
  detected:
    - name: Repository Pattern
      location: src/repositories/
      status: well-implemented

    - name: Factory Pattern
      location: src/factories/
      status: partial

  missing:
    - name: Circuit Breaker
      recommendation: 외부 API 호출에 적용 필요

antiPatterns:
  detected:
    - name: God Object
      location: src/services/MainService.ts
      severity: high
      suggestion: 책임 분리 필요

    - name: Spaghetti Code
      location: src/utils/helpers.ts
      severity: medium
      suggestion: 모듈화 필요

    - name: Premature Optimization
      location: src/cache/CustomCache.ts
      severity: low
      suggestion: 표준 라이브러리 사용 권장
```

### 5. 보안 아키텍처

```yaml
security:
  authentication:
    method: JWT
    status: implemented
    issues: []

  authorization:
    method: RBAC
    status: partial
    issues:
      - Missing row-level security

  dataProtection:
    encryption: AES-256
    status: implemented
    issues: []

  networkSecurity:
    https: enforced
    cors: configured
    issues:
      - CORS too permissive in staging
```

## 리뷰 보고서 템플릿

```markdown
# 아키텍처 리뷰 보고서

## 요약

| 항목 | 점수 | 상태 |
|------|------|------|
| 설계 원칙 | 78/100 | ⚠️ |
| 확장성 | 65/100 | ⚠️ |
| 기술 부채 | 70/100 | ⚠️ |
| 보안 | 85/100 | ✅ |
| **종합** | **74/100** | ⚠️ |

## 주요 발견사항

### Critical
1. God Object 안티패턴 (MainService.ts)
2. 데이터베이스 병목점

### High Priority
1. 기술 부채: 모놀리스 결합도
2. 순환 참조 3건

### Recommendations
1. MainService 분리 (1주)
2. DB 커넥션 풀링 (2일)
3. 통합 테스트 추가 (1주)
```

## 출력 형식

```
🔍 아키텍처 리뷰 완료

종합 점수: 74/100

설계 원칙:
✅ SRP: 준수
⚠️ OCP: 부분 위반 (2건)
✅ LSP: 준수
⚠️ ISP: 부분 위반 (1건)
❌ DIP: 위반 (3건)

확장성:
- 현재 용량: 100 RPS
- 예상 한계: 500 RPS
- 병목점: Database

기술 부채:
- Critical: 1건
- High: 3건
- Medium: 5건
- 총 해소 예상: 4주

권장 조치:
1. [P0] God Object 분리
2. [P1] DB 커넥션 풀링
3. [P1] 순환 참조 해결

생성된 파일:
- docs/reviews/architecture-review-2025-01-10.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/reviews/*.md",
        "command": "echo 'Architecture review saved'"
      }
    ]
  }
}
```

## 관련 명령어

- `/architecture-analyzer` - 아키텍처 분석
- `/code-complexity` - 복잡도 분석
- `/security-scan` - 보안 스캔
