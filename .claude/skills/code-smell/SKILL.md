---
name: code-smell
description: "코드 스멜 탐지. Long Method, Large Class, Feature Envy 등 24가지 스멜 감지. Use for code smell detection, refactoring hints. Keywords: smell, long-method, god-class, feature-envy, dead-code."
---

# Code Smell Detector

코드 스멜을 탐지하고 리팩토링 방안을 제안합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: smell-detector
    trigger: 스멜 탐지 시
    role: 24가지 코드 스멜 패턴 감지

  - name: refactoring-suggester
    trigger: 리팩토링 제안 시
    role: 마틴 파울러의 리팩토링 카탈로그 기반 제안
```

## 코드 스멜 분류

### Bloaters (비대한 코드)

```yaml
bloaters:
  - name: Long Method
    threshold: 50 lines
    description: 너무 긴 메서드
    refactoring: Extract Method

  - name: Large Class
    threshold: 500 lines
    description: 너무 많은 책임을 가진 클래스
    refactoring: Extract Class, Extract Subclass

  - name: Primitive Obsession
    description: 객체 대신 기본 타입 과다 사용
    refactoring: Replace Data Value with Object

  - name: Long Parameter List
    threshold: 5 params
    description: 너무 많은 매개변수
    refactoring: Introduce Parameter Object

  - name: Data Clumps
    description: 함께 다니는 데이터 그룹
    refactoring: Extract Class
```

### Object-Orientation Abusers (OO 오용)

```yaml
ooAbusers:
  - name: Switch Statements
    description: 반복되는 switch/case 문
    refactoring: Replace Conditional with Polymorphism

  - name: Temporary Field
    description: 특정 상황에서만 사용되는 필드
    refactoring: Extract Class

  - name: Refused Bequest
    description: 사용하지 않는 상속 멤버
    refactoring: Replace Inheritance with Delegation

  - name: Alternative Classes with Different Interfaces
    description: 같은 기능, 다른 인터페이스
    refactoring: Rename Method, Extract Superclass
```

### Change Preventers (변경 방해자)

```yaml
changePreventers:
  - name: Divergent Change
    description: 하나의 클래스가 여러 이유로 변경
    refactoring: Extract Class

  - name: Shotgun Surgery
    description: 하나의 변경이 여러 클래스에 영향
    refactoring: Move Method, Move Field

  - name: Parallel Inheritance Hierarchies
    description: 서브클래스 추가 시 다른 계층도 추가 필요
    refactoring: Move Method, Move Field
```

### Dispensables (불필요한 것)

```yaml
dispensables:
  - name: Comments
    description: 나쁜 코드를 설명하는 주석
    refactoring: Extract Method, Rename Method

  - name: Duplicate Code
    description: 중복 코드
    refactoring: Extract Method, Pull Up Method

  - name: Lazy Class
    description: 거의 아무것도 안 하는 클래스
    refactoring: Inline Class

  - name: Data Class
    description: 데이터만 있고 행동이 없는 클래스
    refactoring: Move Method

  - name: Dead Code
    description: 사용되지 않는 코드
    refactoring: Remove Dead Code

  - name: Speculative Generality
    description: 미래를 위한 불필요한 추상화
    refactoring: Collapse Hierarchy, Inline Class
```

### Couplers (결합자)

```yaml
couplers:
  - name: Feature Envy
    description: 다른 클래스의 데이터를 과도하게 사용
    refactoring: Move Method

  - name: Inappropriate Intimacy
    description: 클래스 간 지나친 결합
    refactoring: Move Method, Move Field

  - name: Message Chains
    description: a.b().c().d() 형태의 체인
    refactoring: Hide Delegate

  - name: Middle Man
    description: 위임만 하는 클래스
    refactoring: Remove Middle Man
```

## 탐지 결과 예시

```yaml
smellAnalysis:
  summary:
    totalSmells: 45
    critical: 5
    major: 15
    minor: 25

  findings:
    - smell: Long Method
      severity: critical
      file: src/services/OrderService.ts
      method: processCompleteOrder
      metrics:
        lines: 150
        complexity: 25
      suggestion: |
        다음으로 분리 권장:
        - validateOrder()
        - calculatePricing()
        - applyDiscounts()
        - processPayment()
        - sendNotification()

    - smell: Feature Envy
      severity: major
      file: src/utils/orderHelper.ts
      method: calculateOrderTotal
      metrics:
        externalAccess: 12
        internalAccess: 2
      suggestion: |
        이 메서드는 Order 클래스의 데이터에 과도하게 의존합니다.
        Order 클래스로 이동을 권장합니다.

    - smell: God Class
      severity: critical
      file: src/services/MainService.ts
      metrics:
        methods: 45
        lines: 1200
        responsibilities: 8
      suggestion: |
        단일 책임 원칙 위반. 다음으로 분리 권장:
        - UserService
        - OrderService
        - PaymentService
        - NotificationService
```

## 리팩토링 가이드

```markdown
# Feature Envy 해결

## 현재 코드

```typescript
// src/utils/orderHelper.ts
function calculateOrderTotal(order: Order): number {
  let total = 0;
  for (const item of order.items) {
    total += item.price * item.quantity;
    if (item.discount) {
      total -= item.discount;
    }
  }
  if (order.coupon) {
    total -= order.coupon.amount;
  }
  total += order.shippingFee;
  return total;
}
```

## 리팩토링 후

```typescript
// src/models/Order.ts
class Order {
  calculateTotal(): number {
    const itemsTotal = this.items.reduce(
      (sum, item) => sum + item.calculateSubtotal(),
      0
    );
    const discount = this.coupon?.amount ?? 0;
    return itemsTotal - discount + this.shippingFee;
  }
}

class OrderItem {
  calculateSubtotal(): number {
    return (this.price * this.quantity) - (this.discount ?? 0);
  }
}
```
```

## 출력 형식

```
👃 코드 스멜 분석 완료

분석 대상: 156 파일

발견된 스멜: 45개
- Critical: 5개
- Major: 15개
- Minor: 25개

카테고리별:
- Bloaters: 18개
- OO Abusers: 8개
- Change Preventers: 5개
- Dispensables: 10개
- Couplers: 4개

상위 문제:
1. [Critical] God Class: MainService.ts
2. [Critical] Long Method: processCompleteOrder
3. [Critical] Feature Envy: orderHelper.ts
4. [Major] Data Class: UserDTO.ts
5. [Major] Switch Statements: paymentHandler.ts

권장 조치 우선순위:
1. MainService 분할 (예상: 3일)
2. processCompleteOrder 추출 (예상: 1일)
3. orderHelper → Order 이동 (예상: 2시간)

생성된 파일:
- reports/code-smells.md
- reports/refactoring-guide.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.ts",
        "command": "echo 'Check for code smells'"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-analyzer` - 전체 코드 분석
- `/code-complexity` - 복잡도 분석
- `/refactor` - 리팩토링 수행
