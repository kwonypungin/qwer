---
name: architecture-analyzer
description: "코드베이스 아키텍처 분석. 의존성 그래프, 레이어 분석, 순환 참조 감지, 모듈 경계 검증. Use for architecture analysis, dependency graph, layer violations. Keywords: architecture, dependency, layer, module, coupling, cohesion, circular."
---

# Architecture Analyzer

코드베이스의 아키텍처를 분석하고 개선점을 도출합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: dependency-graph-builder
    trigger: 의존성 분석 시
    role: 모듈 간 의존성 그래프 생성

  - name: architecture-validator
    trigger: 아키텍처 규칙 검증 시
    role: 레이어 위반, 순환 참조 감지

  - name: metrics-calculator
    trigger: 메트릭 계산 시
    role: 결합도, 응집도, 불안정성 지수 계산
```

## 실행 컨텍스트

### 자동 로드 파일
- `conductor/tech-stack.md` - 기술 스택
- `conductor/code_styleguides/architecture.md` - 아키텍처 규칙

## 분석 항목

### 1. 의존성 그래프

```typescript
// 분석 결과 예시
interface DependencyGraph {
  nodes: {
    id: string;
    type: 'module' | 'package' | 'class';
    path: string;
    metrics: {
      afferentCoupling: number;  // 들어오는 의존성
      efferentCoupling: number;  // 나가는 의존성
      instability: number;       // 불안정성 (Ce / (Ca + Ce))
    };
  }[];
  edges: {
    from: string;
    to: string;
    type: 'import' | 'extends' | 'implements';
  }[];
}
```

### 2. 레이어 아키텍처 검증

```yaml
layers:
  - name: presentation
    patterns:
      - src/components/**
      - src/pages/**
    allowedDependencies:
      - application
      - domain

  - name: application
    patterns:
      - src/services/**
      - src/usecases/**
    allowedDependencies:
      - domain
      - infrastructure

  - name: domain
    patterns:
      - src/domain/**
      - src/entities/**
    allowedDependencies: []  # 의존성 없음

  - name: infrastructure
    patterns:
      - src/infrastructure/**
      - src/repositories/**
    allowedDependencies:
      - domain
```

### 3. 순환 참조 감지

```
감지된 순환 참조:
1. userService → orderService → userService
   - src/services/userService.ts:15
   - src/services/orderService.ts:23
   - src/services/userService.ts:42

해결 방안:
- 공통 인터페이스 추출
- 이벤트 기반 통신으로 전환
- 의존성 역전 적용
```

### 4. 모듈 메트릭

```typescript
interface ModuleMetrics {
  // 결합도 (낮을수록 좋음)
  coupling: {
    afferent: number;   // 이 모듈을 의존하는 모듈 수
    efferent: number;   // 이 모듈이 의존하는 모듈 수
  };

  // 응집도 (높을수록 좋음)
  cohesion: {
    lcom: number;       // Lack of Cohesion of Methods
    relational: number; // 관계적 응집도
  };

  // 복잡도
  complexity: {
    cyclomatic: number;
    cognitive: number;
  };

  // 크기
  size: {
    loc: number;        // Lines of Code
    functions: number;
    classes: number;
  };
}
```

### 5. 아키텍처 점수

```yaml
architectureScore:
  overall: 78/100

  breakdown:
    layerCompliance: 85/100
    dependencyHealth: 72/100
    modularization: 80/100
    couplingScore: 75/100

  violations:
    critical: 2
    warning: 8
    info: 15
```

## 분석 보고서 템플릿

```markdown
# 아키텍처 분석 보고서

## 요약
- 전체 점수: 78/100
- 분석 대상: 156개 모듈
- 위반 사항: 2 Critical, 8 Warning

## 레이어 구조

```
┌─────────────────────────────────────┐
│         Presentation (42)           │
├─────────────────────────────────────┤
│         Application (28)            │
├─────────────────────────────────────┤
│           Domain (35)               │
├─────────────────────────────────────┤
│        Infrastructure (51)          │
└─────────────────────────────────────┘
```

## Critical 위반

### 1. 순환 참조
- 위치: userService ↔ orderService
- 영향: 테스트 어려움, 유지보수 복잡성 증가
- 권장: 이벤트 발행/구독 패턴 도입

### 2. 레이어 위반
- 위치: src/domain/User.ts → src/infrastructure/db.ts
- 규칙: Domain은 Infrastructure에 의존 불가
- 권장: Repository 인터페이스 추출
```

## 출력 형식

```
🏗️ 아키텍처 분석 완료

점수: 78/100

모듈 통계:
- 총 모듈: 156개
- 평균 결합도: 4.2
- 평균 응집도: 0.72

위반 사항:
❌ Critical: 2개
⚠️ Warning: 8개
ℹ️ Info: 15개

핫스팟 (개선 우선순위):
1. src/services/orderService.ts (결합도: 12)
2. src/utils/helpers.ts (응집도: 0.23)
3. src/domain/User.ts (레이어 위반)

생성된 파일:
- docs/architecture-report.md
- docs/dependency-graph.svg
- .architecture/rules.yaml
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.ts",
        "command": "node scripts/check-architecture.js --quick"
      }
    ]
  }
}
```

## 관련 명령어

- `/architecture-diagram` - 아키텍처 다이어그램
- `/code-complexity` - 복잡도 분석
- `/architecture-decision` - ADR 작성
