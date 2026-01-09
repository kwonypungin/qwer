---
name: api-mock-server
description: "API 목 서버 자동 생성. OpenAPI 스키마 기반 MSW, JSON Server, Prism 목 서버 구성. Use for API mocking, test fixtures. Keywords: mock, msw, json-server, prism, fixture, stub, fake-api."
---

# API Mock Server

OpenAPI 스키마 기반으로 개발/테스트용 목 서버를 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: mock-data-generator
    trigger: 목 데이터 생성 시
    role: Faker.js 기반 현실적인 테스트 데이터 생성

  - name: msw-handler-generator
    trigger: MSW 핸들러 요청 시
    role: MSW 요청 핸들러 자동 생성
```

## 실행 컨텍스트

### 자동 로드 파일
- `openapi.yaml` - API 스펙
- `conductor/tech-stack.md` - 프론트엔드 프레임워크 확인

## 워크플로우

### 1. 목 서버 타입 선택

```yaml
types:
  msw:
    description: 브라우저/Node.js 목킹
    useCase: 프론트엔드 개발, 통합 테스트

  json-server:
    description: REST API 목 서버
    useCase: 빠른 프로토타이핑

  prism:
    description: OpenAPI 기반 목 서버
    useCase: API 계약 검증
```

### 2. MSW 핸들러 생성

```typescript
// mocks/handlers.ts
import { http, HttpResponse } from 'msw';

const users = generateMockUsers(10);

export const handlers = [
  http.get('/api/users', ({ request }) => {
    const url = new URL(request.url);
    const page = Number(url.searchParams.get('page')) || 1;
    const limit = Number(url.searchParams.get('limit')) || 10;

    const start = (page - 1) * limit;
    const paginatedUsers = users.slice(start, start + limit);

    return HttpResponse.json({
      data: paginatedUsers,
      meta: { total: users.length, page, limit },
    });
  }),

  http.get('/api/users/:id', ({ params }) => {
    const user = users.find(u => u.id === params.id);
    if (!user) {
      return HttpResponse.json(
        { error: 'User not found' },
        { status: 404 }
      );
    }
    return HttpResponse.json(user);
  }),

  http.post('/api/users', async ({ request }) => {
    const data = await request.json();
    const newUser = {
      id: crypto.randomUUID(),
      ...data,
      createdAt: new Date().toISOString(),
    };
    users.push(newUser);
    return HttpResponse.json(newUser, { status: 201 });
  }),
];
```

### 3. 목 데이터 팩토리

```typescript
// mocks/factories.ts
import { faker } from '@faker-js/faker';

export const userFactory = {
  build: (overrides = {}) => ({
    id: faker.string.uuid(),
    name: faker.person.fullName(),
    email: faker.internet.email(),
    avatar: faker.image.avatar(),
    role: faker.helpers.arrayElement(['admin', 'user', 'guest']),
    createdAt: faker.date.past().toISOString(),
    ...overrides,
  }),

  buildList: (count: number, overrides = {}) =>
    Array.from({ length: count }, () => userFactory.build(overrides)),
};

export function generateMockUsers(count = 10) {
  return userFactory.buildList(count);
}
```

### 4. 테스트 셋업

```typescript
// mocks/server.ts
import { setupServer } from 'msw/node';
import { handlers } from './handlers';

export const server = setupServer(...handlers);

// setupTests.ts
beforeAll(() => server.listen());
afterEach(() => server.resetHandlers());
afterAll(() => server.close());
```

### 5. 브라우저 셋업

```typescript
// mocks/browser.ts
import { setupWorker } from 'msw/browser';
import { handlers } from './handlers';

export const worker = setupWorker(...handlers);

// main.tsx (개발 환경)
if (import.meta.env.DEV) {
  const { worker } = await import('./mocks/browser');
  await worker.start({ onUnhandledRequest: 'bypass' });
}
```

## 출력 형식

```
🎭 목 서버 생성 완료

타입: MSW (Mock Service Worker)

생성된 파일:
- mocks/handlers.ts (API 핸들러)
- mocks/factories.ts (데이터 팩토리)
- mocks/server.ts (Node.js 서버)
- mocks/browser.ts (브라우저 워커)
- mocks/data/users.json (시드 데이터)

핸들러 통계:
- GET: 5개
- POST: 3개
- PUT: 2개
- DELETE: 1개

실행 방법:
- 테스트: vitest (자동 연동)
- 개발: npm run dev (자동 시작)
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/mocks/handlers.ts",
        "command": "npx tsc --noEmit mocks/*.ts"
      }
    ]
  }
}
```

## 관련 명령어

- `/api-designer` - API 설계
- `/test-integration` - 통합 테스트
- `/test-e2e` - E2E 테스트
