---
name: util-env
description: "환경 변수 관리. .env 파일 관리, 환경별 설정, 시크릿 검증. Use for environment variable management. Keywords: env, environment, dotenv, config, secrets."
---

# Environment Variable Management

환경 변수와 설정을 안전하게 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: env-validator
    trigger: 환경 변수 검증 시
    role: 필수 환경 변수 존재 확인

  - name: config-generator
    trigger: 설정 생성 시
    role: 환경별 설정 파일 생성

  - name: secret-manager
    trigger: 시크릿 관리 시
    role: 시크릿 안전 저장 가이드
```

## 환경 변수 스키마

```typescript
// env.ts
import { z } from 'zod';

const envSchema = z.object({
  // Application
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  PORT: z.coerce.number().default(3000),
  HOST: z.string().default('localhost'),
  LOG_LEVEL: z.enum(['debug', 'info', 'warn', 'error']).default('info'),

  // Database
  DATABASE_URL: z.string().url(),
  DATABASE_POOL_MIN: z.coerce.number().default(2),
  DATABASE_POOL_MAX: z.coerce.number().default(10),

  // Redis
  REDIS_URL: z.string().url().optional(),

  // Authentication
  JWT_SECRET: z.string().min(32),
  JWT_EXPIRES_IN: z.string().default('15m'),
  REFRESH_TOKEN_EXPIRES_IN: z.string().default('7d'),

  // External Services
  SMTP_HOST: z.string().optional(),
  SMTP_PORT: z.coerce.number().optional(),
  SMTP_USER: z.string().optional(),
  SMTP_PASS: z.string().optional(),

  // AWS
  AWS_REGION: z.string().default('ap-northeast-2'),
  AWS_ACCESS_KEY_ID: z.string().optional(),
  AWS_SECRET_ACCESS_KEY: z.string().optional(),
  S3_BUCKET: z.string().optional(),

  // Feature Flags
  ENABLE_FEATURE_X: z.coerce.boolean().default(false),
});

export type Env = z.infer<typeof envSchema>;

function validateEnv(): Env {
  const result = envSchema.safeParse(process.env);

  if (!result.success) {
    console.error('❌ Invalid environment variables:');
    console.error(result.error.format());
    process.exit(1);
  }

  return result.data;
}

export const env = validateEnv();
```

## .env 파일 템플릿

```bash
# .env.example

# ===================
# Application
# ===================
NODE_ENV=development
PORT=3000
HOST=localhost
LOG_LEVEL=debug

# ===================
# Database
# ===================
DATABASE_URL=postgresql://user:password@localhost:5432/myapp
DATABASE_POOL_MIN=2
DATABASE_POOL_MAX=10

# ===================
# Redis (Optional)
# ===================
REDIS_URL=redis://localhost:6379

# ===================
# Authentication
# ===================
# Generate with: openssl rand -base64 32
JWT_SECRET=your-super-secret-key-at-least-32-chars
JWT_EXPIRES_IN=15m
REFRESH_TOKEN_EXPIRES_IN=7d

# ===================
# Email (Optional)
# ===================
SMTP_HOST=smtp.example.com
SMTP_PORT=587
SMTP_USER=
SMTP_PASS=

# ===================
# AWS (Optional)
# ===================
AWS_REGION=ap-northeast-2
AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
S3_BUCKET=

# ===================
# Feature Flags
# ===================
ENABLE_FEATURE_X=false
```

## 환경별 설정

```typescript
// config/index.ts
import { env } from './env';

interface Config {
  app: {
    name: string;
    env: string;
    port: number;
    host: string;
    logLevel: string;
  };
  database: {
    url: string;
    poolMin: number;
    poolMax: number;
  };
  auth: {
    jwtSecret: string;
    jwtExpiresIn: string;
    refreshExpiresIn: string;
  };
  features: {
    featureX: boolean;
  };
}

const baseConfig: Config = {
  app: {
    name: 'my-app',
    env: env.NODE_ENV,
    port: env.PORT,
    host: env.HOST,
    logLevel: env.LOG_LEVEL,
  },
  database: {
    url: env.DATABASE_URL,
    poolMin: env.DATABASE_POOL_MIN,
    poolMax: env.DATABASE_POOL_MAX,
  },
  auth: {
    jwtSecret: env.JWT_SECRET,
    jwtExpiresIn: env.JWT_EXPIRES_IN,
    refreshExpiresIn: env.REFRESH_TOKEN_EXPIRES_IN,
  },
  features: {
    featureX: env.ENABLE_FEATURE_X,
  },
};

const envConfigs: Record<string, Partial<Config>> = {
  development: {
    app: { ...baseConfig.app, logLevel: 'debug' },
  },
  test: {
    app: { ...baseConfig.app, logLevel: 'error' },
  },
  production: {
    app: { ...baseConfig.app, logLevel: 'info' },
    database: { ...baseConfig.database, poolMin: 5, poolMax: 20 },
  },
};

export const config: Config = {
  ...baseConfig,
  ...envConfigs[env.NODE_ENV],
};
```

## 환경 변수 검증 스크립트

```bash
#!/bin/bash
# scripts/check-env.sh

ENV_FILE=${1:-.env}
EXAMPLE_FILE=.env.example

echo "🔍 환경 변수 검증..."

if [ ! -f "$ENV_FILE" ]; then
  echo "❌ $ENV_FILE 파일이 없습니다"
  echo "cp .env.example .env 로 생성하세요"
  exit 1
fi

# .env.example에서 필수 변수 추출
REQUIRED_VARS=$(grep -E "^[A-Z_]+=" "$EXAMPLE_FILE" | cut -d= -f1)

MISSING=0
for var in $REQUIRED_VARS; do
  # .env에서 값 확인
  VALUE=$(grep -E "^${var}=" "$ENV_FILE" | cut -d= -f2-)

  if [ -z "$VALUE" ]; then
    echo "⚠️ Missing: $var"
    MISSING=$((MISSING + 1))
  fi
done

# 시크릿 검증
if grep -qE "^JWT_SECRET=.{0,31}$" "$ENV_FILE"; then
  echo "❌ JWT_SECRET must be at least 32 characters"
  MISSING=$((MISSING + 1))
fi

if [ $MISSING -eq 0 ]; then
  echo "✅ 모든 환경 변수 설정됨"
else
  echo "❌ $MISSING 개 변수 누락"
  exit 1
fi
```

## Docker 환경 변수

```yaml
# docker-compose.yml
services:
  app:
    build: .
    env_file:
      - .env
    environment:
      - NODE_ENV=production
      - DATABASE_URL=${DATABASE_URL}
    secrets:
      - jwt_secret

secrets:
  jwt_secret:
    external: true
```

## 출력 형식

```
⚙️ 환경 변수 설정 완료

환경: development

검증 결과:
✅ NODE_ENV: development
✅ PORT: 3000
✅ DATABASE_URL: ✓ (설정됨)
✅ JWT_SECRET: ✓ (32자 이상)
⚠️ REDIS_URL: 미설정 (선택사항)
⚠️ SMTP_HOST: 미설정 (선택사항)

생성된 파일:
- .env.example
- src/config/env.ts
- src/config/index.ts
- scripts/check-env.sh

보안 권장사항:
✅ .env가 .gitignore에 포함됨
✅ 시크릿은 환경 변수로 관리
⚠️ 프로덕션에서는 시크릿 매니저 사용 권장

다음 단계:
1. .env.example을 .env로 복사
2. 환경 변수 값 설정
3. npm run check-env로 검증
```

## 관련 명령어

- `/security-secrets` - 시크릿 관리
- `/devops-docker` - Docker 설정
- `/project-init` - 프로젝트 초기화
