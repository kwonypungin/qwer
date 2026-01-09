---
name: code-coverage
description: "테스트 커버리지 분석 및 리포트. 라인/브랜치/함수 커버리지, 미커버 영역 식별. Use for coverage analysis, uncovered code detection. Keywords: coverage, istanbul, nyc, lcov, uncovered, branch."
---

# Code Coverage Analyzer

테스트 커버리지를 분석하고 개선 방안을 제시합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: coverage-analyzer
    trigger: 커버리지 분석 시
    role: 커버리지 데이터 분석 및 리포트 생성

  - name: uncovered-detector
    trigger: 미커버 영역 탐지 시
    role: 테스트되지 않은 코드 경로 식별

  - name: coverage-advisor
    trigger: 개선 제안 시
    role: 커버리지 향상을 위한 테스트 케이스 제안
```

## 커버리지 유형

### 1. Statement Coverage (문장 커버리지)

```typescript
// 4개 문장 중 3개 실행 = 75%
function greet(name: string): string {
  const greeting = 'Hello';         // ✅ 실행됨
  if (name) {                       // ✅ 실행됨
    return `${greeting}, ${name}!`; // ✅ 실행됨
  }
  return greeting;                  // ❌ 미실행
}
```

### 2. Branch Coverage (분기 커버리지)

```typescript
// 4개 분기 중 2개 실행 = 50%
function classify(score: number): string {
  if (score >= 90) {        // 분기 1: ✅, 분기 2: ❌
    return 'A';
  } else if (score >= 80) { // 분기 3: ❌, 분기 4: ❌
    return 'B';
  }
  return 'C';
}
```

### 3. Function Coverage (함수 커버리지)

```typescript
// 3개 함수 중 2개 호출 = 67%
export function add(a: number, b: number) { return a + b; }      // ✅
export function subtract(a: number, b: number) { return a - b; } // ✅
export function multiply(a: number, b: number) { return a * b; } // ❌
```

### 4. Line Coverage (라인 커버리지)

코드 라인별 실행 여부 추적

## 커버리지 리포트

```yaml
coverageReport:
  summary:
    statements: 78.5%
    branches: 65.2%
    functions: 82.1%
    lines: 78.8%

  thresholds:
    statements: 80%
    branches: 70%
    functions: 80%
    lines: 80%

  status: WARNING  # 브랜치 커버리지 미달

  byFile:
    - file: src/services/UserService.ts
      statements: 92%
      branches: 85%
      functions: 100%
      lines: 92%
      status: GOOD

    - file: src/services/OrderService.ts
      statements: 45%
      branches: 32%
      functions: 50%
      lines: 45%
      status: CRITICAL
      uncoveredLines: [45, 67, 89, 102, 115-130]

    - file: src/utils/validator.ts
      statements: 88%
      branches: 75%
      functions: 90%
      lines: 88%
      status: ACCEPTABLE
```

## 미커버 영역 분석

```yaml
uncoveredAnalysis:
  criticalPaths:
    - file: src/services/PaymentService.ts
      function: processRefund
      lines: [78, 95]
      risk: HIGH
      reason: "결제 환불 로직이 테스트되지 않음"

    - file: src/auth/TokenService.ts
      function: refreshToken
      lines: [45, 52, 60]
      risk: HIGH
      reason: "토큰 갱신 로직 미테스트"

  errorHandling:
    - file: src/api/userApi.ts
      branches: ["catch block at line 34", "else at line 56"]
      risk: MEDIUM
      reason: "에러 처리 경로 미테스트"

  edgeCases:
    - file: src/utils/dateUtils.ts
      conditions: ["invalid date", "null input"]
      risk: LOW
      reason: "경계값 테스트 부족"
```

## 테스트 케이스 제안

```markdown
# 커버리지 개선 제안

## 1. PaymentService.processRefund (Critical)

현재 커버리지: 0%
목표: 80%+

### 필요한 테스트 케이스

```typescript
describe('PaymentService.processRefund', () => {
  it('should process full refund successfully', async () => {
    const result = await paymentService.processRefund(orderId, 'full');
    expect(result.status).toBe('refunded');
  });

  it('should process partial refund', async () => {
    const result = await paymentService.processRefund(orderId, 'partial', 50);
    expect(result.refundedAmount).toBe(50);
  });

  it('should throw error for invalid order', async () => {
    await expect(paymentService.processRefund('invalid', 'full'))
      .rejects.toThrow('Order not found');
  });

  it('should handle payment gateway failure', async () => {
    mockGateway.mockRejectedValue(new Error('Gateway error'));
    await expect(paymentService.processRefund(orderId, 'full'))
      .rejects.toThrow('Refund failed');
  });
});
```

예상 커버리지 증가: +8%
```

## 커버리지 트렌드

```yaml
trends:
  weekly:
    - week: '2025-W01'
      statements: 72%
      branches: 58%
    - week: '2025-W02'
      statements: 75%
      branches: 62%
    - week: '2025-W03'
      statements: 78%
      branches: 65%

  analysis:
    direction: improving
    averageGain: 2%/week
    estimatedToGoal: 2 weeks  # 80% 목표 달성까지
```

## 출력 형식

```
📈 커버리지 분석 완료

전체 커버리지:
- Statements: 78.5% (목표: 80%) ⚠️
- Branches: 65.2% (목표: 70%) ⚠️
- Functions: 82.1% (목표: 80%) ✅
- Lines: 78.8% (목표: 80%) ⚠️

파일별 현황:
✅ 80%+: 45개 파일
⚠️ 60-79%: 12개 파일
❌ <60%: 3개 파일

Critical 미커버:
1. PaymentService.processRefund (0%)
2. TokenService.refreshToken (0%)
3. OrderService.cancelOrder (30%)

권장 조치:
1. [P0] processRefund 테스트 추가 (+8% 예상)
2. [P0] refreshToken 테스트 추가 (+5% 예상)
3. [P1] 에러 핸들링 테스트 보강 (+3% 예상)

생성된 파일:
- coverage/lcov-report/index.html
- reports/coverage-analysis.md
- reports/test-suggestions.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:npm test",
        "command": "npx nyc report --reporter=text-summary"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-unit` - 단위 테스트 실행
- `/test-integration` - 통합 테스트 실행
- `/code-metrics` - 전체 메트릭 대시보드
