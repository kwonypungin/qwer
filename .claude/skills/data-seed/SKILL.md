---
name: data-seed
description: "데이터 시딩 및 픽스처 관리. 테스트 데이터 생성, 개발 시드, 팩토리 패턴. Use for test data generation. Keywords: seed, fixture, factory, faker, mock-data."
---

# Data Seeding & Fixtures

테스트 및 개발용 데이터 시딩을 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: factory-builder
    trigger: 팩토리 생성 시
    role: 모델 팩토리 정의

  - name: fixture-generator
    trigger: 픽스처 생성 시
    role: 테스트 픽스처 데이터 생성

  - name: seed-runner
    trigger: 시딩 실행 시
    role: 데이터베이스 시딩 실행
```

## 팩토리 패턴

```typescript
// src/factories/base.factory.ts
import { faker } from '@faker-js/faker';

export abstract class Factory<T> {
  protected abstract definition(): T;

  create(overrides: Partial<T> = {}): T {
    return { ...this.definition(), ...overrides };
  }

  createMany(count: number, overrides: Partial<T> = {}): T[] {
    return Array.from({ length: count }, () => this.create(overrides));
  }

  async persist(overrides: Partial<T> = {}): Promise<T> {
    const data = this.create(overrides);
    // DB 저장 로직
    return data;
  }

  async persistMany(count: number, overrides: Partial<T> = {}): Promise<T[]> {
    const items = this.createMany(count, overrides);
    // 벌크 저장 로직
    return items;
  }
}

// src/factories/user.factory.ts
import { Factory } from './base.factory';
import { faker } from '@faker-js/faker';

interface User {
  id: string;
  email: string;
  name: string;
  role: 'admin' | 'user' | 'guest';
  createdAt: Date;
  profile: {
    avatar: string;
    bio: string;
  };
}

export class UserFactory extends Factory<User> {
  protected definition(): User {
    return {
      id: faker.string.uuid(),
      email: faker.internet.email(),
      name: faker.person.fullName(),
      role: faker.helpers.arrayElement(['admin', 'user', 'guest']),
      createdAt: faker.date.past(),
      profile: {
        avatar: faker.image.avatar(),
        bio: faker.lorem.sentence(),
      },
    };
  }

  // 특수 상태 팩토리
  admin(): User {
    return this.create({ role: 'admin' });
  }

  guest(): User {
    return this.create({ role: 'guest' });
  }

  withProfile(profile: Partial<User['profile']>): User {
    return this.create({
      profile: { ...this.definition().profile, ...profile },
    });
  }
}

export const userFactory = new UserFactory();

// 사용 예시
// const user = userFactory.create();
// const admin = userFactory.admin();
// const users = userFactory.createMany(10);
```

## 복합 팩토리

```typescript
// src/factories/order.factory.ts
import { Factory } from './base.factory';
import { userFactory } from './user.factory';
import { productFactory } from './product.factory';
import { faker } from '@faker-js/faker';

interface OrderItem {
  productId: string;
  quantity: number;
  price: number;
}

interface Order {
  id: string;
  userId: string;
  items: OrderItem[];
  total: number;
  status: 'pending' | 'paid' | 'shipped' | 'delivered';
  createdAt: Date;
}

export class OrderFactory extends Factory<Order> {
  protected definition(): Order {
    const items = this.generateItems(faker.number.int({ min: 1, max: 5 }));
    const total = items.reduce((sum, item) => sum + item.price * item.quantity, 0);

    return {
      id: faker.string.uuid(),
      userId: userFactory.create().id,
      items,
      total,
      status: faker.helpers.arrayElement(['pending', 'paid', 'shipped', 'delivered']),
      createdAt: faker.date.recent(),
    };
  }

  private generateItems(count: number): OrderItem[] {
    return Array.from({ length: count }, () => {
      const product = productFactory.create();
      return {
        productId: product.id,
        quantity: faker.number.int({ min: 1, max: 10 }),
        price: product.price,
      };
    });
  }

  pending(): Order {
    return this.create({ status: 'pending' });
  }

  completed(): Order {
    return this.create({ status: 'delivered' });
  }

  withUser(userId: string): Order {
    return this.create({ userId });
  }

  withItems(items: OrderItem[]): Order {
    const total = items.reduce((sum, item) => sum + item.price * item.quantity, 0);
    return this.create({ items, total });
  }
}

export const orderFactory = new OrderFactory();
```

## 데이터베이스 시더

```typescript
// src/seeds/index.ts
import { PrismaClient } from '@prisma/client';
import { userFactory } from '../factories/user.factory';
import { productFactory } from '../factories/product.factory';
import { orderFactory } from '../factories/order.factory';

const prisma = new PrismaClient();

interface SeedOptions {
  users?: number;
  products?: number;
  orders?: number;
  clean?: boolean;
}

export async function seed(options: SeedOptions = {}): Promise<void> {
  const { users = 10, products = 50, orders = 100, clean = true } = options;

  console.log('🌱 Starting database seed...');

  // 기존 데이터 삭제
  if (clean) {
    console.log('  Cleaning existing data...');
    await prisma.order.deleteMany();
    await prisma.product.deleteMany();
    await prisma.user.deleteMany();
  }

  // 사용자 생성
  console.log(`  Creating ${users} users...`);
  const createdUsers = await Promise.all(
    userFactory.createMany(users).map((user) =>
      prisma.user.create({
        data: {
          email: user.email,
          name: user.name,
          role: user.role,
          profile: {
            create: user.profile,
          },
        },
      })
    )
  );

  // Admin 사용자 보장
  const admin = await prisma.user.upsert({
    where: { email: 'admin@example.com' },
    update: {},
    create: {
      email: 'admin@example.com',
      name: 'Admin User',
      role: 'admin',
    },
  });

  console.log(`    Admin: ${admin.email}`);

  // 상품 생성
  console.log(`  Creating ${products} products...`);
  const createdProducts = await Promise.all(
    productFactory.createMany(products).map((product) =>
      prisma.product.create({ data: product })
    )
  );

  // 주문 생성
  console.log(`  Creating ${orders} orders...`);
  const userIds = createdUsers.map((u) => u.id);
  const productIds = createdProducts.map((p) => p.id);

  for (let i = 0; i < orders; i++) {
    const userId = userIds[Math.floor(Math.random() * userIds.length)];
    const itemCount = Math.floor(Math.random() * 5) + 1;

    await prisma.order.create({
      data: {
        userId,
        status: ['pending', 'paid', 'shipped', 'delivered'][Math.floor(Math.random() * 4)],
        items: {
          create: Array.from({ length: itemCount }, () => ({
            productId: productIds[Math.floor(Math.random() * productIds.length)],
            quantity: Math.floor(Math.random() * 5) + 1,
          })),
        },
      },
    });
  }

  console.log('✅ Seed completed!');
  console.log(`   - Users: ${users + 1}`);
  console.log(`   - Products: ${products}`);
  console.log(`   - Orders: ${orders}`);
}

// 실행
seed()
  .catch((e) => {
    console.error('Seed failed:', e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
```

## 테스트 픽스처

```typescript
// src/fixtures/test-fixtures.ts
import { userFactory } from '../factories/user.factory';
import { orderFactory } from '../factories/order.factory';

// 미리 정의된 테스트 픽스처
export const fixtures = {
  users: {
    alice: userFactory.create({
      id: 'user-alice',
      email: 'alice@test.com',
      name: 'Alice Test',
      role: 'user',
    }),
    bob: userFactory.create({
      id: 'user-bob',
      email: 'bob@test.com',
      name: 'Bob Test',
      role: 'user',
    }),
    admin: userFactory.create({
      id: 'user-admin',
      email: 'admin@test.com',
      name: 'Admin Test',
      role: 'admin',
    }),
  },

  orders: {
    pending: orderFactory.create({
      id: 'order-pending',
      userId: 'user-alice',
      status: 'pending',
    }),
    completed: orderFactory.create({
      id: 'order-completed',
      userId: 'user-bob',
      status: 'delivered',
    }),
  },
};

// 테스트에서 사용
// import { fixtures } from './test-fixtures';
// const { alice, bob } = fixtures.users;
```

## 출력 형식

```
🌱 데이터 시딩 완료

환경: development

생성된 데이터:
├── Users: 100명
│   ├── Admin: 5명
│   ├── User: 80명
│   └── Guest: 15명
├── Products: 500개
│   ├── Electronics: 150개
│   ├── Clothing: 200개
│   └── Other: 150개
└── Orders: 1,000건
    ├── Pending: 250건
    ├── Paid: 300건
    ├── Shipped: 250건
    └── Delivered: 200건

테스트 계정:
- admin@example.com (Admin)
- user@example.com (User)
- guest@example.com (Guest)

명령어:
npm run db:seed         # 시딩 실행
npm run db:seed:clean   # 초기화 후 시딩
npm run db:seed:test    # 테스트 데이터만
```

## 관련 명령어

- `/data-migration` - 마이그레이션
- `/data-schema` - 스키마 설계
- `/test-integration` - 통합 테스트
