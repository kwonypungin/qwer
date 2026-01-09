---
name: test-snapshot
description: "스냅샷 테스트 작성 및 관리. 컴포넌트 출력, API 응답, 설정 스냅샷. Use for snapshot testing, component output, response validation. Keywords: snapshot, jest, vitest, serializer, inline."
---

# Snapshot Test

스냅샷 테스트로 출력 일관성을 검증합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: snapshot-generator
    trigger: 스냅샷 생성 시
    role: 컴포넌트/API 스냅샷 자동 생성

  - name: snapshot-reviewer
    trigger: 스냅샷 변경 시
    role: 의도적 변경과 예기치 않은 변경 구분

  - name: snapshot-cleaner
    trigger: 정리 시
    role: 사용되지 않는 스냅샷 정리
```

## 컴포넌트 스냅샷

### React 컴포넌트

```typescript
// src/components/__tests__/Button.test.tsx
import { render } from '@testing-library/react';
import { Button } from '../Button';

describe('Button', () => {
  it('should match snapshot for primary variant', () => {
    const { container } = render(
      <Button variant="primary">Click me</Button>
    );
    expect(container).toMatchSnapshot();
  });

  it('should match snapshot for disabled state', () => {
    const { container } = render(
      <Button variant="primary" disabled>
        Disabled
      </Button>
    );
    expect(container).toMatchSnapshot();
  });

  it('should match snapshot with icon', () => {
    const { container } = render(
      <Button variant="secondary" icon={<IconPlus />}>
        Add Item
      </Button>
    );
    expect(container).toMatchSnapshot();
  });
});
```

### 생성된 스냅샷 파일

```javascript
// src/components/__tests__/__snapshots__/Button.test.tsx.snap
exports[`Button should match snapshot for primary variant 1`] = `
<div>
  <button
    class="btn btn-primary"
    type="button"
  >
    Click me
  </button>
</div>
`;

exports[`Button should match snapshot for disabled state 1`] = `
<div>
  <button
    class="btn btn-primary btn-disabled"
    disabled=""
    type="button"
  >
    Disabled
  </button>
</div>
`;
```

### 인라인 스냅샷

```typescript
// src/utils/__tests__/format.test.ts
describe('formatCurrency', () => {
  it('should format USD', () => {
    expect(formatCurrency(1234.56, 'USD')).toMatchInlineSnapshot(
      `"$1,234.56"`
    );
  });

  it('should format KRW', () => {
    expect(formatCurrency(10000, 'KRW')).toMatchInlineSnapshot(
      `"₩10,000"`
    );
  });
});
```

## API 응답 스냅샷

```typescript
// tests/api/__tests__/users.test.ts
describe('Users API', () => {
  it('should match user list response shape', async () => {
    const response = await request(app)
      .get('/api/users')
      .expect(200);

    // 동적 값 제외
    expect(response.body).toMatchSnapshot({
      data: expect.arrayContaining([
        expect.objectContaining({
          id: expect.any(String),
          createdAt: expect.any(String),
        }),
      ]),
      meta: {
        total: expect.any(Number),
        page: 1,
        limit: 10,
      },
    });
  });

  it('should match error response format', async () => {
    const response = await request(app)
      .get('/api/users/invalid-id')
      .expect(404);

    expect(response.body).toMatchInlineSnapshot(`
      {
        "error": {
          "code": "NOT_FOUND",
          "message": "User not found",
        },
        "status": 404,
      }
    `);
  });
});
```

## 설정/스키마 스냅샷

```typescript
// tests/config.test.ts
describe('Configuration', () => {
  it('should match database config schema', () => {
    const config = loadConfig('database');
    expect(config).toMatchSnapshot();
  });
});

// tests/schema.test.ts
describe('OpenAPI Schema', () => {
  it('should match API schema', () => {
    const schema = loadOpenAPISchema();
    expect(schema.paths).toMatchSnapshot();
  });
});
```

## 커스텀 시리얼라이저

```typescript
// tests/serializers/date.ts
export const dateSerializer = {
  test: (val: unknown) => val instanceof Date,
  serialize: (val: Date) => `Date<${val.toISOString()}>`,
};

// vitest.setup.ts
import { expect } from 'vitest';
import { dateSerializer } from './serializers/date';

expect.addSnapshotSerializer(dateSerializer);
```

## 스냅샷 업데이트 전략

```yaml
snapshotStrategy:
  updateCriteria:
    - intentionalChange: true
    - prApproved: true
    - testsPass: true

  reviewChecklist:
    - "변경이 의도된 것인가?"
    - "모든 관련 스냅샷이 업데이트되었는가?"
    - "레거시 스냅샷이 정리되었는가?"

  ciConfiguration:
    onPR:
      updateSnapshots: false
      failOnMismatch: true
    onMerge:
      updateSnapshots: true
```

## 스냅샷 모범 사례

```typescript
// ✅ Good: 작고 집중된 스냅샷
it('should render button text', () => {
  const { getByRole } = render(<Button>Submit</Button>);
  expect(getByRole('button')).toMatchSnapshot();
});

// ❌ Bad: 너무 큰 스냅샷
it('should render entire page', () => {
  const { container } = render(<EntirePage />);
  expect(container).toMatchSnapshot(); // 수천 줄의 스냅샷
});

// ✅ Good: 동적 값 처리
it('should match user object', () => {
  expect(user).toMatchSnapshot({
    id: expect.any(String),
    createdAt: expect.any(Date),
    name: 'John Doe',
  });
});

// ❌ Bad: 동적 값으로 인한 플래키 테스트
it('should match user object', () => {
  expect(user).toMatchSnapshot(); // id, createdAt이 매번 다름
});
```

## 출력 형식

```
📸 스냅샷 테스트 완료

테스트 결과:
✅ 45 passed
❌ 3 failed (스냅샷 불일치)
📷 12 snapshots updated

불일치 스냅샷:
1. Button.test.tsx › primary variant
   - class 변경: btn-primary → button-primary

2. UserCard.test.tsx › with avatar
   - 새로운 속성 추가: aria-label

3. api/users.test.ts › list response
   - meta.totalPages 필드 추가

스냅샷 통계:
- 총 스냅샷: 78
- 사용됨: 75
- 미사용: 3 (정리 필요)

다음 단계:
1. 불일치 검토: npx vitest -u
2. 미사용 정리: npx vitest --clearSnapshots

생성된 파일:
- __snapshots__/*.snap
- reports/snapshot-diff.html
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.tsx",
        "command": "npx vitest --testNamePattern snapshot"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-visual` - 시각적 회귀 테스트
- `/test-unit` - 단위 테스트
- `/test-regression` - 회귀 테스트
