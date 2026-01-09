---
name: test-unit
description: "단위 테스트 작성 및 실행. Jest, Vitest, Mocha 지원, 모킹, 스텁, 테스트 패턴. Use for unit testing, mocking, stubbing. Keywords: unit, jest, vitest, mocha, mock, stub, spy, assertion."
---

# Unit Test

단위 테스트를 작성하고 실행합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: test-generator
    trigger: 테스트 생성 시
    role: 함수/클래스 기반 테스트 케이스 자동 생성

  - name: mock-builder
    trigger: 모킹 필요 시
    role: 의존성 모킹 및 스텁 생성

  - name: coverage-tracker
    trigger: 테스트 실행 후
    role: 커버리지 추적 및 리포트
```

## 테스트 프레임워크

### Vitest (권장)

```typescript
// src/__tests__/userService.test.ts
import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { UserService } from '../services/UserService';
import { UserRepository } from '../repositories/UserRepository';

// 모킹
vi.mock('../repositories/UserRepository');

describe('UserService', () => {
  let userService: UserService;
  let mockRepository: jest.Mocked<UserRepository>;

  beforeEach(() => {
    mockRepository = new UserRepository() as jest.Mocked<UserRepository>;
    userService = new UserService(mockRepository);
  });

  afterEach(() => {
    vi.clearAllMocks();
  });

  describe('getUser', () => {
    it('should return user when found', async () => {
      // Given
      const expectedUser = { id: '1', name: 'John', email: 'john@example.com' };
      mockRepository.findById.mockResolvedValue(expectedUser);

      // When
      const result = await userService.getUser('1');

      // Then
      expect(result).toEqual(expectedUser);
      expect(mockRepository.findById).toHaveBeenCalledWith('1');
    });

    it('should throw error when user not found', async () => {
      // Given
      mockRepository.findById.mockResolvedValue(null);

      // When & Then
      await expect(userService.getUser('invalid'))
        .rejects.toThrow('User not found');
    });
  });

  describe('createUser', () => {
    it('should create user with hashed password', async () => {
      // Given
      const input = { name: 'Jane', email: 'jane@example.com', password: 'secret' };
      const savedUser = { id: '2', ...input, password: 'hashed' };
      mockRepository.save.mockResolvedValue(savedUser);

      // When
      const result = await userService.createUser(input);

      // Then
      expect(result.password).not.toBe('secret');
      expect(mockRepository.save).toHaveBeenCalled();
    });

    it('should throw error for duplicate email', async () => {
      // Given
      mockRepository.findByEmail.mockResolvedValue({ id: '1' });

      // When & Then
      await expect(userService.createUser({ email: 'exists@example.com' }))
        .rejects.toThrow('Email already exists');
    });
  });
});
```

### Jest

```typescript
// jest.config.ts
export default {
  preset: 'ts-jest',
  testEnvironment: 'node',
  roots: ['<rootDir>/src'],
  testMatch: ['**/__tests__/**/*.test.ts'],
  collectCoverageFrom: [
    'src/**/*.ts',
    '!src/**/*.d.ts',
    '!src/__tests__/**',
  ],
  coverageThreshold: {
    global: {
      branches: 80,
      functions: 80,
      lines: 80,
      statements: 80,
    },
  },
};
```

## 테스트 패턴

### AAA Pattern (Arrange-Act-Assert)

```typescript
it('should calculate total price with discount', () => {
  // Arrange
  const cart = new ShoppingCart();
  cart.addItem({ price: 100, quantity: 2 });
  cart.applyDiscount(10); // 10%

  // Act
  const total = cart.calculateTotal();

  // Assert
  expect(total).toBe(180);
});
```

### Given-When-Then (BDD)

```typescript
describe('Shopping Cart', () => {
  describe('given a cart with items', () => {
    describe('when applying a percentage discount', () => {
      it('then should reduce total by discount percentage', () => {
        const cart = createCartWithItems([
          { price: 100, quantity: 2 },
        ]);

        cart.applyPercentageDiscount(10);

        expect(cart.total).toBe(180);
      });
    });
  });
});
```

### Test Data Builders

```typescript
// builders/userBuilder.ts
export class UserBuilder {
  private user: Partial<User> = {
    id: 'default-id',
    name: 'Default User',
    email: 'default@example.com',
    role: 'user',
  };

  withId(id: string): this {
    this.user.id = id;
    return this;
  }

  withName(name: string): this {
    this.user.name = name;
    return this;
  }

  withRole(role: UserRole): this {
    this.user.role = role;
    return this;
  }

  build(): User {
    return this.user as User;
  }
}

// 사용
const admin = new UserBuilder().withRole('admin').build();
```

## 모킹 전략

### 함수 모킹

```typescript
import { vi } from 'vitest';

// 함수 스파이
const spy = vi.spyOn(object, 'method');

// 반환값 지정
spy.mockReturnValue('mocked');
spy.mockResolvedValue('async mocked');
spy.mockRejectedValue(new Error('error'));

// 구현 대체
spy.mockImplementation((arg) => arg * 2);
```

### 모듈 모킹

```typescript
// 전체 모듈 모킹
vi.mock('../services/emailService', () => ({
  sendEmail: vi.fn().mockResolvedValue(true),
}));

// 부분 모킹
vi.mock('../utils/helpers', async () => {
  const actual = await vi.importActual('../utils/helpers');
  return {
    ...actual,
    formatDate: vi.fn().mockReturnValue('2025-01-01'),
  };
});
```

### 타이머 모킹

```typescript
describe('Debounce', () => {
  beforeEach(() => {
    vi.useFakeTimers();
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  it('should debounce function calls', () => {
    const fn = vi.fn();
    const debounced = debounce(fn, 100);

    debounced();
    debounced();
    debounced();

    expect(fn).not.toHaveBeenCalled();

    vi.advanceTimersByTime(100);

    expect(fn).toHaveBeenCalledTimes(1);
  });
});
```

## 출력 형식

```
🧪 단위 테스트 완료

테스트 결과:
✅ 45 passed
❌ 2 failed
⏭️ 1 skipped
⏱️ 3.2s

실패한 테스트:
1. UserService › createUser › should hash password
   Expected: "hashed_*"
   Received: "plain_text"

2. OrderService › calculateTotal › should apply discount
   Expected: 90
   Received: 100

커버리지:
- Statements: 82%
- Branches: 75%
- Functions: 88%
- Lines: 82%

생성된 파일:
- coverage/lcov-report/index.html
- reports/test-results.xml
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Write:**/*.ts",
        "command": "npx vitest related --run"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-integration` - 통합 테스트
- `/test-e2e` - E2E 테스트
- `/code-coverage` - 커버리지 분석
