---
name: data-migration
description: "데이터 마이그레이션 관리. 스키마 변경, 데이터 변환, 롤백 전략, 무중단 마이그레이션. Use for data migration, schema changes. Keywords: migration, schema, database, rollback, zero-downtime."
---

# Data Migration

안전한 데이터베이스 마이그레이션을 계획하고 실행합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: schema-analyzer
    trigger: 스키마 분석 시
    role: 현재 스키마 분석 및 변경 영향 평가

  - name: migration-planner
    trigger: 마이그레이션 계획 시
    role: 단계별 마이그레이션 계획 수립

  - name: rollback-designer
    trigger: 롤백 설계 시
    role: 롤백 스크립트 및 전략 설계
```

## Prisma 마이그레이션

```typescript
// prisma/schema.prisma
generator client {
  provider = "prisma-client-js"
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

model User {
  id        String   @id @default(cuid())
  email     String   @unique
  name      String?
  // 새 필드 추가 (nullable로 시작)
  phone     String?  // Step 1: nullable로 추가
  createdAt DateTime @default(now())
  updatedAt DateTime @updatedAt
  orders    Order[]
}
```

```bash
# 마이그레이션 생성
npx prisma migrate dev --name add_phone_to_user

# 프로덕션 적용
npx prisma migrate deploy
```

## 무중단 마이그레이션 전략

```yaml
# 대규모 스키마 변경 단계
zeroDowntimeMigration:
  step1_expand:
    description: "새 스키마 요소 추가 (backward compatible)"
    actions:
      - "새 컬럼 추가 (nullable)"
      - "새 테이블 생성"
      - "새 인덱스 생성 CONCURRENTLY"
    verification:
      - "애플리케이션 정상 동작 확인"
      - "성능 영향 모니터링"

  step2_migrate:
    description: "데이터 마이그레이션"
    actions:
      - "배치로 기존 데이터 마이그레이션"
      - "실시간 듀얼 라이트 설정"
    verification:
      - "데이터 일관성 검증"
      - "마이그레이션 진행률 모니터링"

  step3_code_update:
    description: "애플리케이션 코드 업데이트"
    actions:
      - "새 스키마 사용하도록 코드 변경"
      - "배포"
    verification:
      - "새 스키마로 읽기/쓰기 정상"
      - "에러율 모니터링"

  step4_contract:
    description: "이전 스키마 제거"
    actions:
      - "이전 컬럼/테이블 제거"
      - "불필요한 인덱스 제거"
    verification:
      - "정리 완료 확인"
      - "스토리지 절약 확인"
```

## 마이그레이션 스크립트 템플릿

```sql
-- migrations/001_add_phone_to_users.sql

-- Step 1: Add column (nullable, no default for speed)
ALTER TABLE users ADD COLUMN phone VARCHAR(20);

-- Step 2: Backfill data in batches
DO $$
DECLARE
    batch_size INT := 10000;
    affected INT;
BEGIN
    LOOP
        UPDATE users
        SET phone = 'UNKNOWN'
        WHERE id IN (
            SELECT id FROM users
            WHERE phone IS NULL
            LIMIT batch_size
        );

        GET DIAGNOSTICS affected = ROW_COUNT;
        RAISE NOTICE 'Updated % rows', affected;

        EXIT WHEN affected = 0;

        -- Allow other queries to run
        PERFORM pg_sleep(0.1);
    END LOOP;
END $$;

-- Step 3: Add constraint (after backfill)
ALTER TABLE users ALTER COLUMN phone SET NOT NULL;

-- Step 4: Add index concurrently (non-blocking)
CREATE INDEX CONCURRENTLY idx_users_phone ON users(phone);
```

## 롤백 스크립트

```sql
-- migrations/001_add_phone_to_users.down.sql

-- Rollback: Remove phone column
DROP INDEX CONCURRENTLY IF EXISTS idx_users_phone;
ALTER TABLE users DROP COLUMN IF EXISTS phone;
```

## 데이터 검증

```typescript
// scripts/validate-migration.ts
import { PrismaClient } from '@prisma/client';

async function validateMigration() {
  const prisma = new PrismaClient();

  console.log('Starting migration validation...');

  // 1. Check record counts
  const userCount = await prisma.user.count();
  const usersWithPhone = await prisma.user.count({
    where: { phone: { not: null } },
  });

  console.log(`Total users: ${userCount}`);
  console.log(`Users with phone: ${usersWithPhone}`);

  if (userCount !== usersWithPhone) {
    throw new Error('Migration incomplete: some users missing phone');
  }

  // 2. Check data integrity
  const invalidPhones = await prisma.user.count({
    where: {
      phone: { not: { contains: '' } }, // empty check
    },
  });

  if (invalidPhones > 0) {
    console.warn(`Warning: ${invalidPhones} users have empty phones`);
  }

  // 3. Check indexes
  const indexCheck = await prisma.$queryRaw`
    SELECT indexname FROM pg_indexes
    WHERE tablename = 'users' AND indexname = 'idx_users_phone'
  `;

  if (!indexCheck.length) {
    throw new Error('Index idx_users_phone not found');
  }

  console.log('Migration validation passed!');
  await prisma.$disconnect();
}

validateMigration().catch(console.error);
```

## 출력 형식

```
📦 마이그레이션 계획 생성 완료

변경 사항:
- users 테이블에 phone 컬럼 추가
- NOT NULL 제약조건 추가
- phone 인덱스 생성

예상 영향:
- 영향받는 레코드: 1,234,567개
- 예상 소요 시간: ~15분 (배치 처리)
- 다운타임: 없음 (무중단 마이그레이션)

단계별 계획:
1. [Expand] 컬럼 추가 (nullable)
2. [Migrate] 배치 데이터 마이그레이션
3. [Update] 코드 배포
4. [Contract] NOT NULL 제약조건 추가

생성된 파일:
- prisma/migrations/001_add_phone/migration.sql
- prisma/migrations/001_add_phone/down.sql
- scripts/validate-migration.ts

롤백 명령:
npx prisma migrate rollback
```

## 관련 명령어

- `/data-schema` - 스키마 설계
- `/data-backup` - 백업 관리
- `/data-validation` - 데이터 검증
