---
name: test-regression
description: "회귀 테스트 관리 및 실행. 버그 재발 방지, 핵심 기능 검증, 릴리즈 검증. Use for regression testing, bug prevention, release validation. Keywords: regression, bug, release, baseline, critical-path."
---

# Regression Test

회귀 테스트로 버그 재발과 기능 손상을 방지합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: regression-identifier
    trigger: 변경 분석 시
    role: 영향 받는 테스트 케이스 식별

  - name: critical-path-tester
    trigger: 핵심 경로 테스트 시
    role: 핵심 사용자 경로 검증

  - name: bug-regression-tracker
    trigger: 버그 회귀 추적 시
    role: 수정된 버그의 재발 모니터링
```

## 회귀 테스트 전략

### 변경 기반 테스트 선택

```typescript
// scripts/select-regression-tests.ts
import { execSync } from 'child_process';
import { analyzeImpact } from './impact-analyzer';

async function selectRegressionTests() {
  // 변경된 파일 목록
  const changedFiles = execSync('git diff --name-only HEAD~1')
    .toString()
    .split('\n')
    .filter(Boolean);

  console.log('Changed files:', changedFiles);

  // 영향 분석
  const impactedModules = await analyzeImpact(changedFiles);

  // 관련 테스트 선택
  const testsToRun = new Set<string>();

  for (const module of impactedModules) {
    // 직접 테스트
    testsToRun.add(`**/${module}.test.ts`);

    // 의존하는 모듈의 테스트
    const dependents = await getDependents(module);
    dependents.forEach(d => testsToRun.add(`**/${d}.test.ts`));
  }

  // 항상 실행할 핵심 테스트
  testsToRun.add('**/critical-path.test.ts');
  testsToRun.add('**/smoke.test.ts');

  return Array.from(testsToRun);
}
```

### 버그 회귀 테스트

```typescript
// tests/regression/bug-fixes.test.ts
import { describe, it, expect } from 'vitest';

/**
 * 버그 회귀 테스트
 * 각 테스트는 과거에 발견되고 수정된 버그를 검증합니다.
 * 절대 삭제하지 마세요!
 */
describe('Bug Regression Tests', () => {
  describe('BUG-123: 음수 금액 처리 오류', () => {
    // 원래 버그: 음수 금액이 양수로 변환됨
    // 수정일: 2024-06-15
    // PR: #456
    it('should preserve negative amounts', () => {
      const result = processPayment({ amount: -100 });
      expect(result.amount).toBe(-100);
    });

    it('should reject negative amounts for charges', () => {
      expect(() => chargeCustomer({ amount: -50 }))
        .toThrow('Charge amount must be positive');
    });
  });

  describe('BUG-456: 이메일 검증 우회', () => {
    // 원래 버그: +태그가 있는 이메일이 중복 가입 허용
    // 수정일: 2024-08-22
    // PR: #789
    it('should normalize email addresses with + tags', () => {
      const normalized = normalizeEmail('user+tag@example.com');
      expect(normalized).toBe('user@example.com');
    });

    it('should detect duplicate emails with different + tags', () => {
      await createUser({ email: 'user@example.com' });

      await expect(createUser({ email: 'user+new@example.com' }))
        .rejects.toThrow('Email already exists');
    });
  });

  describe('BUG-789: XSS 취약점', () => {
    // 원래 버그: 댓글에 스크립트 삽입 가능
    // 수정일: 2024-09-10
    // 심각도: Critical
    it('should sanitize script tags in comments', () => {
      const comment = createComment({
        text: '<script>alert("xss")</script>Hello',
      });

      expect(comment.text).not.toContain('<script>');
      expect(comment.text).toContain('Hello');
    });
  });
});
```

### 핵심 경로 테스트

```typescript
// tests/regression/critical-path.test.ts
describe('Critical User Paths', () => {
  describe('User Registration → Login → Purchase', () => {
    it('should complete the full purchase journey', async () => {
      // Step 1: 회원가입
      const user = await registerUser({
        email: 'newuser@example.com',
        password: 'SecurePass123!',
        name: 'New User',
      });
      expect(user.id).toBeDefined();

      // Step 2: 로그인
      const session = await login({
        email: 'newuser@example.com',
        password: 'SecurePass123!',
      });
      expect(session.token).toBeDefined();

      // Step 3: 상품 조회
      const products = await getProducts({ token: session.token });
      expect(products.length).toBeGreaterThan(0);

      // Step 4: 장바구니 추가
      const cart = await addToCart({
        token: session.token,
        productId: products[0].id,
        quantity: 1,
      });
      expect(cart.items).toHaveLength(1);

      // Step 5: 결제
      const order = await checkout({
        token: session.token,
        paymentMethod: 'test_card',
      });
      expect(order.status).toBe('confirmed');

      // Step 6: 주문 확인
      const orderDetails = await getOrder({
        token: session.token,
        orderId: order.id,
      });
      expect(orderDetails.items).toHaveLength(1);
    });
  });

  describe('Password Reset Flow', () => {
    it('should complete password reset', async () => {
      // Step 1: 비밀번호 재설정 요청
      await requestPasswordReset({ email: 'user@example.com' });

      // Step 2: 토큰으로 재설정
      const resetToken = await getResetTokenFromEmail('user@example.com');
      await resetPassword({
        token: resetToken,
        newPassword: 'NewSecurePass456!',
      });

      // Step 3: 새 비밀번호로 로그인
      const session = await login({
        email: 'user@example.com',
        password: 'NewSecurePass456!',
      });
      expect(session.token).toBeDefined();
    });
  });
});
```

### 릴리즈 회귀 테스트 스위트

```yaml
releaseRegressionSuite:
  smoke:
    description: "기본 기능 동작 확인"
    timeout: 5m
    tests:
      - health-check
      - basic-crud
      - authentication

  critical:
    description: "핵심 비즈니스 기능"
    timeout: 15m
    tests:
      - user-registration
      - purchase-flow
      - payment-processing
      - order-management

  integration:
    description: "외부 서비스 연동"
    timeout: 10m
    tests:
      - payment-gateway
      - email-service
      - notification-service

  bugFixes:
    description: "과거 버그 수정 검증"
    timeout: 10m
    tests:
      - bug-regression-tests

  performance:
    description: "성능 회귀 검증"
    timeout: 20m
    tests:
      - response-time-baselines
      - throughput-baselines
```

## 회귀 리포트

```markdown
# 회귀 테스트 리포트

## 릴리즈: v2.5.0
## 실행일: 2025-01-10

### 요약

| 스위트 | 통과 | 실패 | 건너뜀 |
|--------|------|------|--------|
| Smoke | 15 | 0 | 0 |
| Critical | 28 | 1 | 0 |
| Integration | 12 | 0 | 2 |
| Bug Fixes | 45 | 0 | 0 |
| Performance | 8 | 1 | 0 |

### 실패한 테스트

#### 1. Critical: Purchase flow

```
Expected: order.status = 'confirmed'
Received: order.status = 'pending'
```

원인: 결제 서비스 응답 지연
조치: 타임아웃 증가 필요

#### 2. Performance: Response time

```
Expected: p95 < 200ms
Received: p95 = 245ms
```

원인: 새 기능 추가로 인한 쿼리 증가
조치: 쿼리 최적화 필요

### 권장 사항

1. [P0] 결제 플로우 타임아웃 조정
2. [P1] 응답 시간 최적화
3. 릴리즈 승인: ❌ 보류
```

## 출력 형식

```
🔄 회귀 테스트 완료

릴리즈: v2.5.0
변경 파일: 23개

선택된 테스트:
- 변경 기반: 45
- 핵심 경로: 15
- 버그 회귀: 52
- 총: 112

결과:
✅ 110 passed
❌ 2 failed
⏱️ 8m 32s

실패 항목:
1. [Critical] Purchase flow - 타임아웃
2. [Performance] Response time - p95 초과

버그 회귀:
✅ 52/52 버그 수정 유지됨

릴리즈 상태: ⚠️ BLOCKED
- Critical 실패: 1
- Performance 회귀: 1

다음 단계:
1. 결제 플로우 타임아웃 수정
2. 쿼리 성능 최적화
3. 재테스트 후 릴리즈 승인

생성된 파일:
- reports/regression-v2.5.0.html
- reports/regression-v2.5.0.json
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Bash:git push",
        "command": "npm run test:regression:critical"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-smoke` - 스모크 테스트
- `/test-unit` - 단위 테스트
- `/project-release` - 릴리즈 관리
