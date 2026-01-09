---
name: test-mutation
description: "뮤테이션 테스트. 테스트 품질 검증, 뮤턴트 생성, 테스트 효과성 측정. Use for mutation testing, test quality validation. Keywords: mutation, stryker, pitest, mutant, test-quality."
---

# Mutation Test

뮤테이션 테스트로 테스트 스위트의 품질을 검증합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: mutation-runner
    trigger: 뮤테이션 테스트 실행 시
    role: Stryker/PIT 실행 및 뮤턴트 생성

  - name: mutation-analyzer
    trigger: 결과 분석 시
    role: 살아남은 뮤턴트 분석 및 테스트 개선점 도출

  - name: test-improver
    trigger: 테스트 개선 시
    role: 뮤턴트 제거를 위한 테스트 케이스 제안
```

## Stryker (JavaScript/TypeScript)

### 설정

```javascript
// stryker.conf.js
module.exports = {
  mutator: 'typescript',
  packageManager: 'npm',
  reporters: ['html', 'clear-text', 'progress', 'dashboard'],
  testRunner: 'vitest',
  coverageAnalysis: 'perTest',
  tsconfigFile: 'tsconfig.json',
  mutate: [
    'src/**/*.ts',
    '!src/**/*.test.ts',
    '!src/**/*.spec.ts',
  ],
  thresholds: {
    high: 80,
    low: 60,
    break: 50,
  },
  dashboard: {
    project: 'github.com/myorg/myproject',
    version: 'main',
  },
};
```

### 뮤테이션 연산자

```yaml
mutationOperators:
  arithmeticOperator:
    description: 산술 연산자 변경
    example:
      before: "a + b"
      after: "a - b"

  conditionalExpression:
    description: 조건문 변경
    example:
      before: "if (a > b)"
      after: "if (a >= b)"

  equalityOperator:
    description: 동등 연산자 변경
    example:
      before: "a === b"
      after: "a !== b"

  logicalOperator:
    description: 논리 연산자 변경
    example:
      before: "a && b"
      after: "a || b"

  unaryOperator:
    description: 단항 연산자 변경
    example:
      before: "++i"
      after: "--i"

  updateOperator:
    description: 업데이트 연산자 변경
    example:
      before: "i++"
      after: "i--"

  stringLiteral:
    description: 문자열 리터럴 변경
    example:
      before: '"hello"'
      after: '""'

  arrayDeclaration:
    description: 배열 선언 변경
    example:
      before: "[1, 2, 3]"
      after: "[]"

  blockStatement:
    description: 블록문 제거
    example:
      before: "if (x) { doSomething(); }"
      after: "if (x) { }"
```

## 뮤테이션 테스트 예시

### 원본 코드

```typescript
// src/utils/math.ts
export function calculateDiscount(price: number, discount: number): number {
  if (discount < 0 || discount > 100) {
    throw new Error('Invalid discount');
  }

  if (discount === 0) {
    return price;
  }

  const discountAmount = price * (discount / 100);
  return price - discountAmount;
}
```

### 테스트 코드

```typescript
// src/utils/math.test.ts
describe('calculateDiscount', () => {
  it('should return original price for 0% discount', () => {
    expect(calculateDiscount(100, 0)).toBe(100);
  });

  it('should calculate 10% discount', () => {
    expect(calculateDiscount(100, 10)).toBe(90);
  });

  it('should throw for negative discount', () => {
    expect(() => calculateDiscount(100, -1)).toThrow('Invalid discount');
  });
});
```

### 생성된 뮤턴트

```yaml
mutants:
  - id: 1
    operator: conditionalExpression
    location: "math.ts:2"
    original: "discount < 0 || discount > 100"
    mutated: "discount <= 0 || discount > 100"
    status: survived  # 테스트가 감지 못함!

  - id: 2
    operator: equalityOperator
    location: "math.ts:6"
    original: "discount === 0"
    mutated: "discount !== 0"
    status: killed  # 테스트가 감지함

  - id: 3
    operator: arithmeticOperator
    location: "math.ts:10"
    original: "price - discountAmount"
    mutated: "price + discountAmount"
    status: killed

  - id: 4
    operator: conditionalExpression
    location: "math.ts:2"
    original: "discount > 100"
    mutated: "discount >= 100"
    status: survived  # 테스트가 감지 못함!
```

### 살아남은 뮤턴트 분석

```markdown
# 살아남은 뮤턴트 분석

## Mutant #1: discount <= 0
- 위치: math.ts:2
- 문제: discount가 정확히 0일 때 경계값 테스트 없음
- 해결: 0% 할인의 유효성 테스트 추가

```typescript
it('should accept 0% discount as valid', () => {
  expect(() => calculateDiscount(100, 0)).not.toThrow();
});
```

## Mutant #4: discount >= 100
- 위치: math.ts:2
- 문제: 100% 할인에 대한 경계값 테스트 없음
- 해결: 100% 할인 테스트 추가

```typescript
it('should throw for discount over 100', () => {
  expect(() => calculateDiscount(100, 101)).toThrow('Invalid discount');
});

it('should accept exactly 100% discount', () => {
  expect(calculateDiscount(100, 100)).toBe(0);
});
```
```

## 뮤테이션 스코어 계산

```yaml
mutationScore:
  formula: "killed / (total - equivalent) * 100"

  breakdown:
    total: 25
    killed: 18
    survived: 5
    equivalent: 2
    timeout: 0
    noCoverage: 0

  score: 78.3%  # 18 / (25 - 2) * 100

  thresholds:
    excellent: ">= 85%"
    good: ">= 70%"
    acceptable: ">= 60%"
    poor: "< 60%"

  currentRating: "good"
```

## 출력 형식

```
🧬 뮤테이션 테스트 완료

뮤테이션 스코어: 78.3% (Good)

통계:
- 총 뮤턴트: 25
- 제거됨: 18
- 살아남음: 5
- 동등함: 2

파일별 결과:
┌─────────────────────┬───────┬────────┬─────────┐
│ File                │ Score │ Killed │ Survived│
├─────────────────────┼───────┼────────┼─────────┤
│ math.ts             │ 75%   │ 6      │ 2       │
│ validator.ts        │ 85%   │ 8      │ 1       │
│ formatter.ts        │ 70%   │ 4      │ 2       │
└─────────────────────┴───────┴────────┴─────────┘

살아남은 뮤턴트 (테스트 개선 필요):
1. [math.ts:2] discount <= 0 (경계값)
2. [math.ts:2] discount >= 100 (경계값)
3. [validator.ts:15] email !== null (null 체크)
4. [formatter.ts:8] "" (빈 문자열)
5. [formatter.ts:22] [] (빈 배열)

권장 테스트 추가:
1. 경계값 테스트 (0, 100)
2. null/undefined 입력 테스트
3. 빈 값 테스트

생성된 파일:
- reports/mutation/html/index.html
- reports/mutation/mutation.json
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.test.ts",
        "command": "npx stryker run --reporters progress"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-unit` - 단위 테스트
- `/code-coverage` - 커버리지 분석
- `/test-regression` - 회귀 테스트
