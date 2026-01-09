---
name: test-fuzzing
description: "퍼징 테스트. 무작위 입력 생성, 엣지 케이스 발견, 크래시 탐지. Use for fuzz testing, random input, crash detection. Keywords: fuzz, fuzzing, random, crash, property-based, fast-check."
---

# Fuzz Test

퍼징 테스트로 예기치 않은 입력에 대한 견고성을 검증합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: fuzz-generator
    trigger: 퍼즈 입력 생성 시
    role: 무작위 및 경계값 입력 생성

  - name: crash-analyzer
    trigger: 크래시 분석 시
    role: 크래시 원인 분석 및 재현 케이스 생성

  - name: coverage-guided-fuzzer
    trigger: 커버리지 기반 퍼징 시
    role: 코드 커버리지 기반 입력 최적화
```

## Fast-check (Property-Based Testing)

### 기본 속성 테스트

```typescript
// tests/fuzz/math.fuzz.ts
import fc from 'fast-check';
import { describe, it, expect } from 'vitest';

describe('Math functions fuzzing', () => {
  describe('add', () => {
    it('should be commutative', () => {
      fc.assert(
        fc.property(fc.integer(), fc.integer(), (a, b) => {
          return add(a, b) === add(b, a);
        })
      );
    });

    it('should be associative', () => {
      fc.assert(
        fc.property(fc.integer(), fc.integer(), fc.integer(), (a, b, c) => {
          return add(add(a, b), c) === add(a, add(b, c));
        })
      );
    });

    it('should have identity element', () => {
      fc.assert(
        fc.property(fc.integer(), (a) => {
          return add(a, 0) === a;
        })
      );
    });
  });

  describe('sort', () => {
    it('should maintain array length', () => {
      fc.assert(
        fc.property(fc.array(fc.integer()), (arr) => {
          return sort(arr).length === arr.length;
        })
      );
    });

    it('should be idempotent', () => {
      fc.assert(
        fc.property(fc.array(fc.integer()), (arr) => {
          const sorted = sort(arr);
          return JSON.stringify(sort(sorted)) === JSON.stringify(sorted);
        })
      );
    });

    it('should produce sorted output', () => {
      fc.assert(
        fc.property(fc.array(fc.integer()), (arr) => {
          const sorted = sort(arr);
          for (let i = 1; i < sorted.length; i++) {
            if (sorted[i - 1] > sorted[i]) return false;
          }
          return true;
        })
      );
    });
  });
});
```

### API 입력 퍼징

```typescript
// tests/fuzz/api.fuzz.ts
import fc from 'fast-check';
import request from 'supertest';
import { app } from '../../src/app';

describe('API Fuzzing', () => {
  describe('POST /api/users', () => {
    it('should handle any string input for name', () => {
      fc.assert(
        fc.asyncProperty(fc.string(), async (name) => {
          const response = await request(app)
            .post('/api/users')
            .send({ name, email: 'test@example.com', password: 'password' });

          // 서버가 크래시하지 않아야 함
          expect([200, 201, 400, 422]).toContain(response.status);
        }),
        { numRuns: 100 }
      );
    });

    it('should reject malicious email inputs', () => {
      fc.assert(
        fc.asyncProperty(
          fc.oneof(
            fc.string(),
            fc.constant('<script>alert("xss")</script>'),
            fc.constant('test@example.com\nBcc: attacker@evil.com'),
            fc.constant('a'.repeat(10000) + '@example.com'),
          ),
          async (email) => {
            const response = await request(app)
              .post('/api/users')
              .send({ name: 'Test', email, password: 'password' });

            // 서버가 안전하게 거부해야 함
            if (response.status === 201) {
              // 생성된 경우 이메일이 정리되어야 함
              expect(response.body.email).not.toContain('<script>');
              expect(response.body.email).not.toContain('\n');
            }
            return true;
          }
        ),
        { numRuns: 50 }
      );
    });
  });

  describe('JSON Parsing', () => {
    it('should handle any JSON structure', () => {
      fc.assert(
        fc.asyncProperty(fc.json(), async (json) => {
          const response = await request(app)
            .post('/api/data')
            .send(json);

          // 서버가 크래시하지 않아야 함
          expect(response.status).toBeDefined();
          return true;
        }),
        { numRuns: 200 }
      );
    });
  });
});
```

### 커스텀 Arbitrary

```typescript
// tests/fuzz/arbitraries.ts
import fc from 'fast-check';

// 유효한 이메일 생성
export const emailArbitrary = fc
  .tuple(
    fc.stringOf(fc.constantFrom(...'abcdefghijklmnopqrstuvwxyz0123456789')),
    fc.constantFrom('gmail.com', 'example.com', 'test.org'),
  )
  .map(([local, domain]) => `${local}@${domain}`);

// 유효한 사용자 객체 생성
export const userArbitrary = fc.record({
  name: fc.string({ minLength: 1, maxLength: 100 }),
  email: emailArbitrary,
  age: fc.integer({ min: 0, max: 150 }),
  role: fc.constantFrom('admin', 'user', 'guest'),
});

// SQL 인젝션 시도 입력
export const sqlInjectionArbitrary = fc.oneof(
  fc.constant("'; DROP TABLE users; --"),
  fc.constant("1' OR '1'='1"),
  fc.constant("admin'--"),
  fc.constant("1; SELECT * FROM passwords"),
  fc.string(),
);

// XSS 시도 입력
export const xssArbitrary = fc.oneof(
  fc.constant('<script>alert("xss")</script>'),
  fc.constant('<img src=x onerror=alert("xss")>'),
  fc.constant('javascript:alert("xss")'),
  fc.constant('<svg onload=alert("xss")>'),
  fc.string(),
);
```

### 보안 퍼징

```typescript
// tests/fuzz/security.fuzz.ts
import fc from 'fast-check';
import { sqlInjectionArbitrary, xssArbitrary } from './arbitraries';

describe('Security Fuzzing', () => {
  describe('SQL Injection Prevention', () => {
    it('should escape SQL injection attempts in search', () => {
      fc.assert(
        fc.asyncProperty(sqlInjectionArbitrary, async (query) => {
          const response = await request(app)
            .get('/api/users/search')
            .query({ q: query });

          // 서버가 크래시하지 않아야 함
          expect([200, 400]).toContain(response.status);

          // SQL 에러 메시지가 노출되지 않아야 함
          if (response.status === 500) {
            expect(response.body.error).not.toMatch(/sql|syntax|query/i);
          }

          return true;
        }),
        { numRuns: 100 }
      );
    });
  });

  describe('XSS Prevention', () => {
    it('should sanitize XSS attempts in user input', () => {
      fc.assert(
        fc.asyncProperty(xssArbitrary, async (input) => {
          const response = await request(app)
            .post('/api/comments')
            .send({ text: input });

          if (response.status === 201) {
            // 저장된 데이터에 스크립트가 없어야 함
            expect(response.body.text).not.toMatch(/<script/i);
            expect(response.body.text).not.toMatch(/javascript:/i);
            expect(response.body.text).not.toMatch(/on\w+=/i);
          }

          return true;
        }),
        { numRuns: 100 }
      );
    });
  });
});
```

## 크래시 재현

```typescript
// 크래시 발견 시 자동 생성되는 재현 케이스
describe('Crash Reproduction', () => {
  it('reproduces crash from fuzz run #1234', () => {
    // 퍼징에서 발견된 입력
    const crashInput = {
      name: '\u0000\u001f',
      email: 'a'.repeat(256) + '@b.c',
      data: Array(1000).fill({ nested: { deep: 'value' } }),
    };

    // 이 입력으로 크래시가 발생하면 테스트 실패
    expect(() => processUserInput(crashInput)).not.toThrow();
  });
});
```

## 출력 형식

```
🎲 퍼징 테스트 완료

실행: 5,000 iterations

결과:
✅ 12 properties passed
❌ 2 properties failed

발견된 문제:
1. [Critical] Buffer Overflow
   속성: should handle long strings
   입력: 'a'.repeat(1_000_000)
   증상: Heap out of memory
   재현: tests/crashes/crash-001.ts

2. [High] Unhandled Exception
   속성: should parse any JSON
   입력: {"__proto__": {"polluted": true}}
   증상: Prototype pollution
   재현: tests/crashes/crash-002.ts

커버리지 증가:
- Before: 78%
- After: 85%
- 새 경로 발견: 12

축소된 반례:
- Original input: 1,523 bytes
- Shrunk input: 23 bytes

생성된 파일:
- tests/crashes/crash-*.ts (재현 케이스)
- reports/fuzz-coverage.html
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/validators/*.ts",
        "command": "npm run test:fuzz -- --numRuns=100"
      }
    ]
  }
}
```

## 관련 명령어

- `/security-scan` - 보안 스캔
- `/test-unit` - 단위 테스트
- `/security-penetration` - 침투 테스트
