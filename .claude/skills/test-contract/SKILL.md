---
name: test-contract
description: "계약 테스트 작성 및 실행. Consumer-Driven Contracts, Pact, 서비스 간 계약 검증. Use for contract testing, CDC, API compatibility. Keywords: contract, pact, cdc, consumer-driven, provider, compatibility."
---

# Contract Test

소비자 주도 계약 테스트로 서비스 간 호환성을 검증합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: contract-generator
    trigger: 계약 생성 시
    role: Consumer/Provider 계약 자동 생성

  - name: contract-verifier
    trigger: 계약 검증 시
    role: Provider 구현이 계약을 충족하는지 검증

  - name: compatibility-checker
    trigger: 호환성 검사 시
    role: 버전 간 호환성 분석
```

## Pact (Consumer-Driven Contracts)

### Consumer 테스트

```typescript
// consumer/tests/userApi.pact.ts
import { PactV4, MatchersV3 } from '@pact-foundation/pact';
import { UserApiClient } from '../src/clients/UserApiClient';

const { like, eachLike, string, integer, iso8601DateTime } = MatchersV3;

const provider = new PactV4({
  consumer: 'frontend-app',
  provider: 'user-service',
});

describe('User API Contract', () => {
  describe('GET /api/users/:id', () => {
    it('should return user details', async () => {
      await provider
        .addInteraction()
        .given('a user with ID 1 exists')
        .uponReceiving('a request for user 1')
        .withRequest({
          method: 'GET',
          path: '/api/users/1',
          headers: {
            Accept: 'application/json',
          },
        })
        .willRespondWith({
          status: 200,
          headers: {
            'Content-Type': 'application/json',
          },
          body: {
            id: string('1'),
            name: string('John Doe'),
            email: string('john@example.com'),
            role: string('user'),
            createdAt: iso8601DateTime(),
            profile: like({
              avatar: string('https://example.com/avatar.jpg'),
              bio: string('Software developer'),
            }),
          },
        })
        .executeTest(async (mockServer) => {
          const client = new UserApiClient(mockServer.url);
          const user = await client.getUser('1');

          expect(user.id).toBe('1');
          expect(user.name).toBe('John Doe');
        });
    });

    it('should return 404 for non-existent user', async () => {
      await provider
        .addInteraction()
        .given('no user with ID 999 exists')
        .uponReceiving('a request for non-existent user')
        .withRequest({
          method: 'GET',
          path: '/api/users/999',
        })
        .willRespondWith({
          status: 404,
          body: {
            error: {
              code: string('NOT_FOUND'),
              message: string('User not found'),
            },
          },
        })
        .executeTest(async (mockServer) => {
          const client = new UserApiClient(mockServer.url);

          await expect(client.getUser('999')).rejects.toThrow('User not found');
        });
    });
  });

  describe('POST /api/users', () => {
    it('should create a new user', async () => {
      await provider
        .addInteraction()
        .given('the email is not taken')
        .uponReceiving('a request to create a user')
        .withRequest({
          method: 'POST',
          path: '/api/users',
          headers: {
            'Content-Type': 'application/json',
          },
          body: {
            name: string('Jane Doe'),
            email: string('jane@example.com'),
            password: string('SecurePass123'),
          },
        })
        .willRespondWith({
          status: 201,
          body: {
            id: string(),
            name: string('Jane Doe'),
            email: string('jane@example.com'),
            role: string('user'),
            createdAt: iso8601DateTime(),
          },
        })
        .executeTest(async (mockServer) => {
          const client = new UserApiClient(mockServer.url);
          const user = await client.createUser({
            name: 'Jane Doe',
            email: 'jane@example.com',
            password: 'SecurePass123',
          });

          expect(user.name).toBe('Jane Doe');
        });
    });
  });
});
```

### Provider 검증

```typescript
// provider/tests/pactVerifier.ts
import { Verifier } from '@pact-foundation/pact';
import { app } from '../src/app';

describe('Pact Verification', () => {
  let server: Server;

  beforeAll(async () => {
    server = app.listen(3001);
    await seedTestData();
  });

  afterAll(async () => {
    server.close();
    await cleanupTestData();
  });

  it('should validate the expectations of frontend-app', async () => {
    const verifier = new Verifier({
      provider: 'user-service',
      providerBaseUrl: 'http://localhost:3001',
      pactUrls: ['./pacts/frontend-app-user-service.json'],
      // 또는 Pact Broker 사용
      // pactBrokerUrl: 'https://pact-broker.example.com',
      // consumerVersionTags: ['main', 'production'],
      stateHandlers: {
        'a user with ID 1 exists': async () => {
          await db.users.create({
            id: '1',
            name: 'John Doe',
            email: 'john@example.com',
            role: 'user',
          });
        },
        'no user with ID 999 exists': async () => {
          await db.users.deleteMany({ id: '999' });
        },
        'the email is not taken': async () => {
          await db.users.deleteMany({ email: 'jane@example.com' });
        },
      },
      publishVerificationResult: process.env.CI === 'true',
      providerVersion: process.env.GIT_COMMIT || '1.0.0',
    });

    await verifier.verifyProvider();
  });
});
```

## 계약 파일 구조

```json
{
  "consumer": {
    "name": "frontend-app"
  },
  "provider": {
    "name": "user-service"
  },
  "interactions": [
    {
      "description": "a request for user 1",
      "providerState": "a user with ID 1 exists",
      "request": {
        "method": "GET",
        "path": "/api/users/1",
        "headers": {
          "Accept": "application/json"
        }
      },
      "response": {
        "status": 200,
        "headers": {
          "Content-Type": "application/json"
        },
        "body": {
          "id": "1",
          "name": "John Doe",
          "email": "john@example.com"
        },
        "matchingRules": {
          "body": {
            "$.id": { "match": "type" },
            "$.name": { "match": "type" },
            "$.email": { "match": "type" }
          }
        }
      }
    }
  ],
  "metadata": {
    "pactSpecification": {
      "version": "4.0"
    }
  }
}
```

## Pact Broker 워크플로우

```yaml
pactBrokerWorkflow:
  consumer:
    - step: "Consumer 테스트 실행"
      command: "npm run test:pact"

    - step: "계약 발행"
      command: |
        pact-broker publish ./pacts \
          --consumer-app-version $GIT_COMMIT \
          --branch $GIT_BRANCH \
          --broker-base-url $PACT_BROKER_URL

  provider:
    - step: "계약 검증"
      command: |
        npm run test:pact:verify -- \
          --provider-app-version $GIT_COMMIT

    - step: "검증 결과 발행"
      automatic: true

  deployment:
    - step: "배포 가능 여부 확인"
      command: |
        pact-broker can-i-deploy \
          --pacticipant user-service \
          --version $GIT_COMMIT \
          --to-environment production
```

## 출력 형식

```
📜 계약 테스트 완료

Consumer: frontend-app
Provider: user-service

Consumer 테스트:
✅ GET /api/users/:id - user exists
✅ GET /api/users/:id - user not found
✅ POST /api/users - create user
✅ GET /api/users - list users

Provider 검증:
✅ 4/4 interactions verified

계약 파일:
- pacts/frontend-app-user-service.json

Pact Broker:
- 계약 발행됨: v1.2.3
- Can I Deploy: ✅ Yes

호환성 매트릭스:
┌─────────────────┬─────────┬─────────┬─────────┐
│ Consumer        │ v1.0.0  │ v1.1.0  │ v1.2.0  │
├─────────────────┼─────────┼─────────┼─────────┤
│ user-service    │         │         │         │
│ v2.0.0          │ ❌      │ ✅      │ ✅      │
│ v2.1.0          │ ❌      │ ✅      │ ✅      │
│ v2.2.0          │ ❌      │ ✅      │ ✅      │
└─────────────────┴─────────┴─────────┴─────────┘

생성된 파일:
- pacts/*.json
- reports/pact-verification.html
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/api/**/*.ts",
        "command": "npm run test:pact"
      }
    ]
  }
}
```

## 관련 명령어

- `/api-designer` - API 설계
- `/test-integration` - 통합 테스트
- `/api-versioning` - API 버전 관리
