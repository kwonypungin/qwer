---
name: data-validation
description: "데이터 유효성 검증. 스키마 검증, 비즈니스 규칙 검사, 데이터 품질 모니터링. Use for data validation, quality checks. Keywords: validation, schema, quality, integrity, rules."
---

# Data Validation

데이터 품질을 보장하기 위한 유효성 검증 시스템을 구축합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: schema-validator
    trigger: 스키마 검증 시
    role: 입력 데이터 스키마 검증

  - name: rule-checker
    trigger: 규칙 검사 시
    role: 비즈니스 규칙 검증

  - name: quality-monitor
    trigger: 품질 모니터링 시
    role: 데이터 품질 메트릭 수집
```

## Zod 스키마 검증

```typescript
// validation/schemas/user.ts
import { z } from 'zod';

// 기본 스키마
export const userSchema = z.object({
  id: z.string().cuid(),
  email: z.string().email('유효한 이메일을 입력하세요'),
  name: z.string().min(2, '이름은 2자 이상이어야 합니다').max(100),
  age: z.number().int().min(0).max(150).optional(),
  phone: z.string().regex(/^01[0-9]-[0-9]{4}-[0-9]{4}$/, '전화번호 형식이 올바르지 않습니다').optional(),
  role: z.enum(['admin', 'user', 'guest']).default('user'),
  metadata: z.record(z.unknown()).optional(),
  createdAt: z.date(),
  updatedAt: z.date(),
});

// 생성 스키마 (일부 필드 제외)
export const createUserSchema = userSchema.omit({
  id: true,
  createdAt: true,
  updatedAt: true,
});

// 업데이트 스키마 (모든 필드 선택적)
export const updateUserSchema = createUserSchema.partial();

// 쿼리 스키마
export const userQuerySchema = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
  sort: z.enum(['createdAt', 'name', 'email']).default('createdAt'),
  order: z.enum(['asc', 'desc']).default('desc'),
  search: z.string().optional(),
  role: z.enum(['admin', 'user', 'guest']).optional(),
});

// 타입 추론
export type User = z.infer<typeof userSchema>;
export type CreateUser = z.infer<typeof createUserSchema>;
export type UpdateUser = z.infer<typeof updateUserSchema>;
export type UserQuery = z.infer<typeof userQuerySchema>;
```

## 비즈니스 규칙 검증

```typescript
// validation/rules/business-rules.ts
import { z } from 'zod';

// 커스텀 검증 함수
const validateBusinessRules = (data: unknown) => {
  const rules = [
    {
      name: 'email-domain',
      validate: (user: any) =>
        !user.role === 'admin' || user.email.endsWith('@company.com'),
      message: '관리자는 회사 이메일만 사용할 수 있습니다',
    },
    {
      name: 'age-restriction',
      validate: (user: any) => !user.age || user.age >= 18,
      message: '18세 이상만 가입할 수 있습니다',
    },
  ];

  const errors: string[] = [];
  for (const rule of rules) {
    if (!rule.validate(data)) {
      errors.push(rule.message);
    }
  }

  return errors.length === 0 ? true : errors;
};

// Zod에 커스텀 검증 추가
export const userWithBusinessRules = userSchema.refine(
  (data) => validateBusinessRules(data) === true,
  (data) => ({
    message: (validateBusinessRules(data) as string[]).join(', '),
  })
);
```

## API 미들웨어

```typescript
// middleware/validate.ts
import { Request, Response, NextFunction } from 'express';
import { AnyZodObject, ZodError } from 'zod';

export const validate =
  (schema: AnyZodObject) =>
  async (req: Request, res: Response, next: NextFunction) => {
    try {
      await schema.parseAsync({
        body: req.body,
        query: req.query,
        params: req.params,
      });
      return next();
    } catch (error) {
      if (error instanceof ZodError) {
        return res.status(400).json({
          error: 'Validation Error',
          details: error.errors.map((e) => ({
            path: e.path.join('.'),
            message: e.message,
          })),
        });
      }
      return next(error);
    }
  };

// 사용 예
app.post(
  '/users',
  validate(z.object({ body: createUserSchema })),
  createUserHandler
);
```

## 데이터 품질 검사

```typescript
// validation/quality/data-quality.ts
interface QualityCheck {
  name: string;
  query: string;
  threshold: number;
  severity: 'error' | 'warning' | 'info';
}

const qualityChecks: QualityCheck[] = [
  {
    name: 'null_emails',
    query: 'SELECT COUNT(*) FROM users WHERE email IS NULL',
    threshold: 0,
    severity: 'error',
  },
  {
    name: 'duplicate_emails',
    query: `
      SELECT COUNT(*) FROM (
        SELECT email, COUNT(*) as cnt
        FROM users
        GROUP BY email
        HAVING COUNT(*) > 1
      ) duplicates
    `,
    threshold: 0,
    severity: 'error',
  },
  {
    name: 'invalid_phone_format',
    query: `
      SELECT COUNT(*) FROM users
      WHERE phone IS NOT NULL
      AND phone !~ '^01[0-9]-[0-9]{4}-[0-9]{4}$'
    `,
    threshold: 0,
    severity: 'warning',
  },
  {
    name: 'orphan_orders',
    query: `
      SELECT COUNT(*) FROM orders o
      LEFT JOIN users u ON o.user_id = u.id
      WHERE u.id IS NULL
    `,
    threshold: 0,
    severity: 'error',
  },
];

async function runQualityChecks(prisma: PrismaClient): Promise<QualityReport> {
  const results: QualityResult[] = [];

  for (const check of qualityChecks) {
    const [result] = await prisma.$queryRawUnsafe<{ count: number }[]>(
      check.query
    );
    const count = Number(result.count);

    results.push({
      name: check.name,
      count,
      passed: count <= check.threshold,
      severity: check.severity,
    });
  }

  return {
    timestamp: new Date(),
    results,
    passed: results.every((r) => r.passed),
  };
}
```

## 출력 형식

```
✅ 데이터 검증 완료

검증 대상: users 테이블

스키마 검증:
- 필수 필드: id, email, name, createdAt ✅
- 이메일 형식: 유효 ✅
- 열거형 값: role (admin|user|guest) ✅

비즈니스 규칙:
- 관리자 이메일 도메인: ✅
- 나이 제한: ✅

품질 검사:
┌─────────────────────┬───────┬────────┐
│ 검사 항목           │ 건수  │ 상태   │
├─────────────────────┼───────┼────────┤
│ null_emails         │ 0     │ ✅     │
│ duplicate_emails    │ 0     │ ✅     │
│ invalid_phone       │ 12    │ ⚠️     │
│ orphan_orders       │ 0     │ ✅     │
└─────────────────────┴───────┴────────┘

권장 조치:
- 12건의 잘못된 전화번호 형식 수정 필요
```

## 관련 명령어

- `/data-schema` - 스키마 설계
- `/data-migration` - 마이그레이션
- `/test-integration` - 통합 테스트
