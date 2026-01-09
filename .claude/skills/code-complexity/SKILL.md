---
name: code-complexity
description: "코드 복잡도 분석. Cyclomatic, Cognitive 복잡도 측정, 핫스팟 식별, 리팩토링 우선순위. Use for complexity analysis, hotspot detection. Keywords: complexity, cyclomatic, cognitive, hotspot, refactor-priority."
---

# Code Complexity Analyzer

코드 복잡도를 분석하여 리팩토링 우선순위를 도출합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: complexity-calculator
    trigger: 복잡도 계산 시
    role: Cyclomatic/Cognitive 복잡도 계산

  - name: hotspot-identifier
    trigger: 핫스팟 분석 시
    role: 변경 빈도 + 복잡도 기반 핫스팟 식별

  - name: refactor-prioritizer
    trigger: 우선순위 결정 시
    role: 리팩토링 우선순위 및 ROI 계산
```

## 실행 컨텍스트

### 자동 로드 파일

- 프로젝트 소스 코드
- Git 히스토리 (변경 빈도 분석)

## 복잡도 유형

### 1. Cyclomatic Complexity

분기점 수 기반 복잡도:

```
CC = E - N + 2P
E: 엣지 수
N: 노드 수
P: 연결 컴포넌트 수
```

```typescript
// CC = 4 (if, else if, else, return)
function categorize(score: number): string {
  if (score >= 90) {        // +1
    return 'A';
  } else if (score >= 80) { // +1
    return 'B';
  } else if (score >= 70) { // +1
    return 'C';
  } else {
    return 'F';
  }
}
```

평가 기준:

```yaml
cyclomaticComplexity:
  1-10: Low (good)
  11-20: Moderate (acceptable)
  21-50: High (needs refactoring)
  50+: Very High (critical)
```

### 2. Cognitive Complexity

인간의 이해 난이도 기반 복잡도:

```typescript
// Cognitive = 7
function processOrder(order: Order): Result {
  if (!order.items.length) {       // +1 (nesting 0)
    return { error: 'Empty' };
  }

  let total = 0;
  for (const item of order.items) { // +1 (nesting 0)
    if (item.discount) {            // +2 (nesting 1, +1 for nesting)
      total += item.price * (1 - item.discount);
    } else {                        // +1 (else)
      total += item.price;
    }

    if (item.quantity > 10) {       // +2 (nesting 1)
      total *= 0.95;
    }
  }

  return { total };
}
```

평가 기준:

```yaml
cognitiveComplexity:
  0-5: Simple
  6-10: Moderate
  11-20: Complex
  20+: Very Complex
```

### 3. 핫스팟 분석

```yaml
hotspots:
  formula: complexity * changeFrequency

  results:
    - file: src/services/OrderService.ts
      complexity: 45
      changeFrequency: 28  # 최근 6개월 커밋
      hotspotScore: 1260
      recommendation: "분리 우선순위 1위"

    - file: src/utils/validation.ts
      complexity: 32
      changeFrequency: 15
      hotspotScore: 480
      recommendation: "리팩토링 고려"

    - file: src/config/constants.ts
      complexity: 5
      changeFrequency: 40
      hotspotScore: 200
      recommendation: "복잡도 낮음, 유지"
```

### 4. 함수별 복잡도

```yaml
functions:
  - name: processPayment
    file: src/payment/processor.ts
    cyclomatic: 25
    cognitive: 32
    loc: 150
    params: 6
    status: critical

  - name: validateOrder
    file: src/orders/validator.ts
    cyclomatic: 18
    cognitive: 22
    loc: 80
    params: 3
    status: warning

  - name: formatDate
    file: src/utils/date.ts
    cyclomatic: 3
    cognitive: 2
    loc: 15
    params: 2
    status: good
```

### 5. 모듈별 복잡도

```yaml
modules:
  - name: src/services/
    avgCyclomatic: 12
    avgCognitive: 15
    totalLOC: 3500
    filesAboveThreshold: 4

  - name: src/utils/
    avgCyclomatic: 6
    avgCognitive: 8
    totalLOC: 1200
    filesAboveThreshold: 1
```

## 리팩토링 권장사항

```markdown
# 복잡도 기반 리팩토링 가이드

## 즉시 조치 필요

### 1. processPayment (CC: 25, Cog: 32)

**문제점:**
- 너무 많은 조건 분기
- 중첩된 if문
- 긴 메서드

**권장 리팩토링:**
```typescript
// Before: 하나의 거대한 함수
function processPayment(payment) {
  // 150줄의 복잡한 로직
}

// After: 책임 분리
function processPayment(payment) {
  const validated = validatePayment(payment);
  const calculated = calculateAmount(validated);
  const result = executeTransaction(calculated);
  return formatResult(result);
}
```

**예상 효과:**
- CC: 25 → 8
- Cog: 32 → 10
- 테스트 용이성 향상
```

## 출력 형식

```
📈 복잡도 분석 완료

분석 대상: 156 파일, 423 함수

요약:
- 평균 Cyclomatic: 8.5
- 평균 Cognitive: 10.2
- 임계값 초과: 12개 함수

핫스팟 (상위 5개):
1. OrderService.ts (점수: 1260)
2. PaymentProcessor.ts (점수: 890)
3. UserValidator.ts (점수: 650)
4. ReportGenerator.ts (점수: 520)
5. DataTransformer.ts (점수: 480)

상태별 분포:
✅ Good (CC ≤ 10): 380개 (90%)
⚠️ Warning (CC 11-20): 35개 (8%)
❌ Critical (CC > 20): 8개 (2%)

권장 조치:
1. processPayment 함수 분리
2. validateOrder 조건 단순화
3. generateReport 추상화

생성된 파일:
- reports/complexity-analysis.md
- reports/hotspots.json
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.ts",
        "command": "npx ts-complexity src/ --threshold 15"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-analyzer` - 전체 코드 분석
- `/refactor` - 리팩토링 수행
- `/code-smell` - 코드 스멜 분석
