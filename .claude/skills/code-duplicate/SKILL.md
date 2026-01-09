---
name: code-duplicate
description: "중복 코드 탐지 및 제거 지원. 클론 탐지, 유사 코드 분석, 추상화 제안. Use for duplicate detection, clone analysis. Keywords: duplicate, clone, copy-paste, redundant, similar-code."
---

# Code Duplicate Detector

중복 코드를 탐지하고 제거 방안을 제안합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: clone-detector
    trigger: 중복 탐지 시
    role: Type 1-4 클론 탐지

  - name: similarity-analyzer
    trigger: 유사도 분석 시
    role: 코드 블록 간 유사도 계산

  - name: abstraction-advisor
    trigger: 추상화 제안 시
    role: DRY 원칙 기반 추상화 방안 제시
```

## 클론 유형

### Type 1: Exact Clone

동일한 코드 (공백/주석만 다름):

```typescript
// File A
function calculateTax(amount: number): number {
  return amount * 0.1;
}

// File B (100% 동일)
function calculateTax(amount: number): number {
  return amount * 0.1;
}
```

### Type 2: Renamed Clone

변수/함수명만 다름:

```typescript
// File A
function calculateTax(amount: number): number {
  const rate = 0.1;
  return amount * rate;
}

// File B (이름만 다름)
function computeTax(price: number): number {
  const taxRate = 0.1;
  return price * taxRate;
}
```

### Type 3: Near Miss Clone

일부 문장 추가/수정/삭제:

```typescript
// File A
function processOrder(order: Order): void {
  validateOrder(order);
  calculateTotal(order);
  saveOrder(order);
}

// File B (한 줄 추가)
function processOrder(order: Order): void {
  validateOrder(order);
  applyDiscount(order);  // 추가됨
  calculateTotal(order);
  saveOrder(order);
}
```

### Type 4: Semantic Clone

다른 구현, 같은 기능:

```typescript
// File A - for loop
function sum(numbers: number[]): number {
  let total = 0;
  for (let i = 0; i < numbers.length; i++) {
    total += numbers[i];
  }
  return total;
}

// File B - reduce
function sum(numbers: number[]): number {
  return numbers.reduce((acc, num) => acc + num, 0);
}
```

## 분석 결과 형식

```yaml
duplicateAnalysis:
  summary:
    totalFiles: 156
    filesWithDuplicates: 23
    duplicateBlocks: 45
    duplicatedLines: 680
    duplicationRatio: 4.5%

  clones:
    - type: Type1
      similarity: 100%
      locations:
        - file: src/services/userService.ts
          lines: [45, 62]
        - file: src/services/orderService.ts
          lines: [78, 95]
      recommendation: "공통 유틸 함수로 추출"

    - type: Type2
      similarity: 95%
      locations:
        - file: src/validators/userValidator.ts
          lines: [10, 35]
        - file: src/validators/productValidator.ts
          lines: [15, 40]
      recommendation: "제네릭 검증 함수 생성"

    - type: Type3
      similarity: 85%
      locations:
        - file: src/api/userApi.ts
          lines: [20, 50]
        - file: src/api/orderApi.ts
          lines: [25, 55]
      recommendation: "베이스 API 클래스 추출"
```

## 추상화 제안

```markdown
# 중복 제거 제안

## 1. API 에러 핸들링 (5개 파일에서 중복)

### 현재 코드 (각 파일에 존재)

```typescript
try {
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`HTTP ${response.status}`);
  }
  return response.json();
} catch (error) {
  console.error('API Error:', error);
  throw error;
}
```

### 제안: 공통 유틸리티

```typescript
// src/utils/api.ts
export async function fetchJson<T>(url: string): Promise<T> {
  try {
    const response = await fetch(url);
    if (!response.ok) {
      throw new ApiError(response.status, response.statusText);
    }
    return response.json();
  } catch (error) {
    logger.error('API Error:', error);
    throw error;
  }
}
```

### 적용 후

```typescript
// 각 파일에서
import { fetchJson } from '@/utils/api';

const users = await fetchJson<User[]>('/api/users');
```

## 2. 검증 로직 (3개 파일에서 중복)

### 제안: 검증 빌더 패턴

```typescript
// src/utils/validator.ts
export class Validator<T> {
  private rules: ValidationRule<T>[] = [];

  required(field: keyof T): this {
    this.rules.push({ field, type: 'required' });
    return this;
  }

  minLength(field: keyof T, min: number): this {
    this.rules.push({ field, type: 'minLength', value: min });
    return this;
  }

  validate(data: T): ValidationResult {
    // 공통 검증 로직
  }
}
```
```

## 출력 형식

```
🔍 중복 코드 분석 완료

요약:
- 분석 파일: 156개
- 중복 블록: 45개
- 중복 라인: 680줄
- 중복률: 4.5%

클론 유형별:
- Type 1 (완전 동일): 8개
- Type 2 (이름만 다름): 15개
- Type 3 (유사): 18개
- Type 4 (의미적): 4개

핫스팟 (중복 많은 파일):
1. src/api/*.ts (12개 블록)
2. src/validators/*.ts (8개 블록)
3. src/services/*.ts (6개 블록)

권장 조치:
1. [높음] API 에러 핸들링 통합 (5개 파일)
2. [높음] 검증 로직 추상화 (3개 파일)
3. [중간] 날짜 포맷팅 유틸화 (4개 파일)

예상 절감:
- 제거 가능 라인: 450줄
- 유지보수 포인트: 45 → 15

생성된 파일:
- reports/duplicate-analysis.md
- reports/duplicates.json
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Write",
        "command": "npx jscpd src/ --threshold 5"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-analyzer` - 전체 코드 분석
- `/refactor` - 리팩토링 수행
- `/code-smell` - 코드 스멜 분석
