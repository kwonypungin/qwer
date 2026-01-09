---
name: test-integration
description: "통합 테스트 작성 및 실행. API 테스트, DB 테스트, 서비스 간 통합. Use for integration testing, API testing, database testing. Keywords: integration, api-test, database, supertest, testcontainers."
---

# Integration Test

서비스 간 통합 테스트를 작성하고 실행합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: integration-test-generator
    trigger: 통합 테스트 생성 시
    role: API 엔드포인트 및 서비스 통합 테스트 생성

  - name: test-environment-manager
    trigger: 테스트 환경 설정 시
    role: 테스트 DB, 컨테이너 설정 관리

  - name: fixture-generator
    trigger: 테스트 데이터 필요 시
    role: 테스트 픽스처 및 시드 데이터 생성
```

## API 통합 테스트

### Supertest + Vitest

```typescript
// tests/integration/api/users.test.ts
import { describe, it, expect, beforeAll, afterAll, beforeEach } from 'vitest';
import request from 'supertest';
import { app } from '../../../src/app';
import { db } from '../../../src/db';
import { UserFactory } from '../../factories/userFactory';

describe('Users API', () => {
  beforeAll(async () => {
    await db.connect();
  });

  afterAll(async () => {
    await db.disconnect();
  });

  beforeEach(async () => {
    await db.clear();
  });

  describe('GET /api/users', () => {
    it('should return paginated users', async () => {
      // Given
      await UserFactory.createMany(15);

      // When
      const response = await request(app)
        .get('/api/users')
        .query({ page: 1, limit: 10 })
        .expect(200);

      // Then
      expect(response.body.data).toHaveLength(10);
      expect(response.body.meta).toEqual({
        page: 1,
        limit: 10,
        total: 15,
        totalPages: 2,
      });
    });

    it('should filter users by role', async () => {
      // Given
      await UserFactory.create({ role: 'admin' });
      await UserFactory.createMany(5, { role: 'user' });

      // When
      const response = await request(app)
        .get('/api/users')
        .query({ role: 'admin' })
        .expect(200);

      // Then
      expect(response.body.data).toHaveLength(1);
      expect(response.body.data[0].role).toBe('admin');
    });
  });

  describe('POST /api/users', () => {
    it('should create user with valid data', async () => {
      // Given
      const userData = {
        name: 'John Doe',
        email: 'john@example.com',
        password: 'SecurePass123!',
      };

      // When
      const response = await request(app)
        .post('/api/users')
        .send(userData)
        .expect(201);

      // Then
      expect(response.body).toMatchObject({
        name: 'John Doe',
        email: 'john@example.com',
      });
      expect(response.body.password).toBeUndefined();

      // DB 확인
      const dbUser = await db.users.findByEmail('john@example.com');
      expect(dbUser).toBeTruthy();
    });

    it('should return 400 for invalid email', async () => {
      // Given
      const userData = {
        name: 'John',
        email: 'invalid-email',
        password: 'pass',
      };

      // When
      const response = await request(app)
        .post('/api/users')
        .send(userData)
        .expect(400);

      // Then
      expect(response.body.errors).toContainEqual(
        expect.objectContaining({ field: 'email' })
      );
    });

    it('should return 409 for duplicate email', async () => {
      // Given
      await UserFactory.create({ email: 'exists@example.com' });

      // When
      const response = await request(app)
        .post('/api/users')
        .send({ email: 'exists@example.com', name: 'New', password: 'pass' })
        .expect(409);

      // Then
      expect(response.body.error).toBe('Email already exists');
    });
  });

  describe('Authentication Flow', () => {
    it('should complete login and access protected resource', async () => {
      // Given
      const user = await UserFactory.create({
        email: 'test@example.com',
        password: 'password123',
      });

      // When - Login
      const loginResponse = await request(app)
        .post('/api/auth/login')
        .send({ email: 'test@example.com', password: 'password123' })
        .expect(200);

      const { token } = loginResponse.body;

      // Then - Access protected resource
      const profileResponse = await request(app)
        .get('/api/users/me')
        .set('Authorization', `Bearer ${token}`)
        .expect(200);

      expect(profileResponse.body.email).toBe('test@example.com');
    });
  });
});
```

## 데이터베이스 통합 테스트

### Testcontainers

```typescript
// tests/integration/db/setup.ts
import { PostgreSqlContainer } from '@testcontainers/postgresql';
import { PrismaClient } from '@prisma/client';

let container: PostgreSqlContainer;
let prisma: PrismaClient;

export async function setupTestDatabase() {
  container = await new PostgreSqlContainer()
    .withDatabase('test')
    .withUsername('test')
    .withPassword('test')
    .start();

  const connectionString = container.getConnectionUri();
  process.env.DATABASE_URL = connectionString;

  prisma = new PrismaClient();
  await prisma.$connect();

  // 마이그레이션 실행
  await execSync('npx prisma migrate deploy');

  return prisma;
}

export async function teardownTestDatabase() {
  await prisma.$disconnect();
  await container.stop();
}
```

### 트랜잭션 롤백 패턴

```typescript
// tests/integration/db/userRepository.test.ts
import { describe, it, expect, beforeEach, afterEach } from 'vitest';
import { prisma } from '../setup';
import { UserRepository } from '../../../src/repositories/UserRepository';

describe('UserRepository', () => {
  let repository: UserRepository;

  beforeEach(async () => {
    // 트랜잭션 시작
    await prisma.$executeRaw`BEGIN`;
    repository = new UserRepository(prisma);
  });

  afterEach(async () => {
    // 롤백
    await prisma.$executeRaw`ROLLBACK`;
  });

  describe('findByEmail', () => {
    it('should find user by email', async () => {
      // Given
      await prisma.user.create({
        data: { email: 'test@example.com', name: 'Test' },
      });

      // When
      const user = await repository.findByEmail('test@example.com');

      // Then
      expect(user).toBeTruthy();
      expect(user?.name).toBe('Test');
    });
  });
});
```

## 서비스 통합 테스트

```typescript
// tests/integration/services/orderService.test.ts
describe('OrderService Integration', () => {
  let orderService: OrderService;
  let userService: UserService;
  let paymentService: PaymentService;
  let inventoryService: InventoryService;

  beforeAll(async () => {
    // 실제 서비스 인스턴스 (목 아님)
    userService = container.resolve(UserService);
    paymentService = container.resolve(PaymentService);
    inventoryService = container.resolve(InventoryService);
    orderService = new OrderService(
      userService,
      paymentService,
      inventoryService
    );
  });

  describe('createOrder', () => {
    it('should create order and update inventory', async () => {
      // Given
      const user = await UserFactory.create();
      const product = await ProductFactory.create({ stock: 10 });

      // When
      const order = await orderService.createOrder({
        userId: user.id,
        items: [{ productId: product.id, quantity: 2 }],
      });

      // Then
      expect(order.status).toBe('pending');

      // 재고 확인
      const updatedProduct = await inventoryService.getProduct(product.id);
      expect(updatedProduct.stock).toBe(8);
    });

    it('should rollback on payment failure', async () => {
      // Given
      const user = await UserFactory.create();
      const product = await ProductFactory.create({ stock: 10 });

      // 결제 실패 시뮬레이션
      vi.spyOn(paymentService, 'processPayment')
        .mockRejectedValue(new Error('Payment failed'));

      // When & Then
      await expect(orderService.createOrder({
        userId: user.id,
        items: [{ productId: product.id, quantity: 2 }],
        paymentMethod: 'card',
      })).rejects.toThrow('Payment failed');

      // 재고 롤백 확인
      const product = await inventoryService.getProduct(product.id);
      expect(product.stock).toBe(10);
    });
  });
});
```

## 출력 형식

```
🔗 통합 테스트 완료

환경:
- Database: PostgreSQL (Testcontainers)
- API Server: Express

테스트 결과:
✅ 28 passed
❌ 1 failed
⏱️ 12.5s

실패한 테스트:
1. OrderService › createOrder › should rollback on payment failure
   Error: Inventory not rolled back
   Expected stock: 10
   Actual stock: 8

API 커버리지:
- Endpoints tested: 15/18
- Methods: GET(8), POST(5), PUT(2)

생성된 파일:
- reports/integration-test-results.xml
- reports/api-coverage.json
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/api/**/*.ts",
        "command": "npm run test:integration -- --grep 'API'"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-unit` - 단위 테스트
- `/test-e2e` - E2E 테스트
- `/test-contract` - 계약 테스트
