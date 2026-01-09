---
name: test-smoke
description: "스모크 테스트 작성 및 실행. 핵심 기능 빠른 검증, 배포 전 확인, 헬스 체크. Use for smoke testing, quick validation, deployment checks. Keywords: smoke, sanity, health-check, deployment, quick-test."
---

# Smoke Test

스모크 테스트로 핵심 기능을 빠르게 검증합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: smoke-test-runner
    trigger: 스모크 테스트 실행 시
    role: 핵심 기능 빠른 검증

  - name: health-checker
    trigger: 헬스 체크 시
    role: 서비스 상태 확인

  - name: deployment-validator
    trigger: 배포 검증 시
    role: 배포 후 기본 기능 확인
```

## 스모크 테스트 구조

### 헬스 체크

```typescript
// tests/smoke/health.smoke.ts
import { describe, it, expect } from 'vitest';
import request from 'supertest';

const BASE_URL = process.env.SMOKE_TEST_URL || 'http://localhost:3000';

describe('Health Check', () => {
  it('should return healthy status', async () => {
    const response = await request(BASE_URL)
      .get('/health')
      .expect(200);

    expect(response.body).toMatchObject({
      status: 'healthy',
      version: expect.any(String),
    });
  });

  it('should have database connection', async () => {
    const response = await request(BASE_URL)
      .get('/health/db')
      .expect(200);

    expect(response.body.database).toBe('connected');
  });

  it('should have cache connection', async () => {
    const response = await request(BASE_URL)
      .get('/health/cache')
      .expect(200);

    expect(response.body.cache).toBe('connected');
  });
});
```

### 인증 스모크 테스트

```typescript
// tests/smoke/auth.smoke.ts
describe('Authentication Smoke', () => {
  const testUser = {
    email: 'smoke-test@example.com',
    password: process.env.SMOKE_TEST_PASSWORD!,
  };

  it('should login with valid credentials', async () => {
    const response = await request(BASE_URL)
      .post('/api/auth/login')
      .send(testUser)
      .expect(200);

    expect(response.body.token).toBeDefined();
  });

  it('should reject invalid credentials', async () => {
    await request(BASE_URL)
      .post('/api/auth/login')
      .send({ email: testUser.email, password: 'wrong' })
      .expect(401);
  });

  it('should access protected route with token', async () => {
    const loginResponse = await request(BASE_URL)
      .post('/api/auth/login')
      .send(testUser);

    const { token } = loginResponse.body;

    await request(BASE_URL)
      .get('/api/users/me')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
  });
});
```

### API 스모크 테스트

```typescript
// tests/smoke/api.smoke.ts
describe('API Smoke', () => {
  let authToken: string;

  beforeAll(async () => {
    const response = await request(BASE_URL)
      .post('/api/auth/login')
      .send({
        email: 'smoke-test@example.com',
        password: process.env.SMOKE_TEST_PASSWORD,
      });
    authToken = response.body.token;
  });

  describe('Users API', () => {
    it('GET /api/users should return list', async () => {
      const response = await request(BASE_URL)
        .get('/api/users')
        .set('Authorization', `Bearer ${authToken}`)
        .expect(200);

      expect(Array.isArray(response.body.data)).toBe(true);
    });
  });

  describe('Products API', () => {
    it('GET /api/products should return list', async () => {
      const response = await request(BASE_URL)
        .get('/api/products')
        .expect(200);

      expect(Array.isArray(response.body.data)).toBe(true);
    });
  });

  describe('Orders API', () => {
    it('GET /api/orders should return list', async () => {
      const response = await request(BASE_URL)
        .get('/api/orders')
        .set('Authorization', `Bearer ${authToken}`)
        .expect(200);

      expect(Array.isArray(response.body.data)).toBe(true);
    });
  });
});
```

### UI 스모크 테스트

```typescript
// tests/smoke/ui.smoke.ts
import { test, expect } from '@playwright/test';

test.describe('UI Smoke Tests', () => {
  test('home page loads', async ({ page }) => {
    await page.goto('/');
    await expect(page).toHaveTitle(/My App/);
    await expect(page.locator('header')).toBeVisible();
    await expect(page.locator('footer')).toBeVisible();
  });

  test('login page loads', async ({ page }) => {
    await page.goto('/login');
    await expect(page.locator('form')).toBeVisible();
    await expect(page.getByLabel('Email')).toBeVisible();
    await expect(page.getByLabel('Password')).toBeVisible();
  });

  test('navigation works', async ({ page }) => {
    await page.goto('/');

    await page.click('a[href="/products"]');
    await expect(page).toHaveURL('/products');

    await page.click('a[href="/about"]');
    await expect(page).toHaveURL('/about');
  });

  test('search functionality works', async ({ page }) => {
    await page.goto('/');

    await page.fill('[data-testid="search-input"]', 'test');
    await page.click('[data-testid="search-button"]');

    await expect(page).toHaveURL(/search\?q=test/);
  });
});
```

## 배포 스모크 테스트

```typescript
// tests/smoke/deployment.smoke.ts
describe('Post-Deployment Smoke', () => {
  const environments = {
    staging: 'https://staging.example.com',
    production: 'https://api.example.com',
  };

  const env = process.env.DEPLOY_ENV || 'staging';
  const baseUrl = environments[env];

  it('should have correct deployment version', async () => {
    const response = await request(baseUrl).get('/health');

    expect(response.body.version).toBe(process.env.DEPLOY_VERSION);
    expect(response.body.environment).toBe(env);
  });

  it('should have valid SSL certificate', async () => {
    // SSL 검증은 자동으로 수행됨
    await request(baseUrl).get('/health').expect(200);
  });

  it('should respond within SLA', async () => {
    const start = Date.now();
    await request(baseUrl).get('/health');
    const duration = Date.now() - start;

    expect(duration).toBeLessThan(1000); // 1초 이내
  });

  it('should have proper CORS headers', async () => {
    const response = await request(baseUrl)
      .options('/api/users')
      .set('Origin', 'https://app.example.com');

    expect(response.headers['access-control-allow-origin']).toBeDefined();
  });
});
```

## 스모크 테스트 설정

```yaml
smokeTestConfig:
  timeout: 30s  # 각 테스트 타임아웃
  retries: 2    # 실패 시 재시도
  parallel: false  # 순차 실행

  environments:
    local:
      url: http://localhost:3000
      skipAuth: true

    staging:
      url: https://staging.example.com
      credentials:
        email: smoke-test@example.com
        password: ${SMOKE_TEST_PASSWORD}

    production:
      url: https://api.example.com
      credentials:
        email: smoke-test@example.com
        password: ${SMOKE_TEST_PASSWORD}

  criticalTests:
    - health-check
    - authentication
    - core-api-endpoints

  schedule:
    staging: "*/5 * * * *"  # 5분마다
    production: "*/15 * * * *"  # 15분마다
```

## CI/CD 통합

```yaml
# .github/workflows/smoke-test.yml
name: Smoke Test

on:
  deployment_status:
  workflow_dispatch:
    inputs:
      environment:
        description: 'Environment to test'
        required: true
        default: 'staging'

jobs:
  smoke:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Run Smoke Tests
        run: |
          npm run test:smoke
        env:
          SMOKE_TEST_URL: ${{ vars.SMOKE_TEST_URL }}
          SMOKE_TEST_PASSWORD: ${{ secrets.SMOKE_TEST_PASSWORD }}

      - name: Notify on Failure
        if: failure()
        uses: slackapi/slack-github-action@v1
        with:
          payload: |
            {
              "text": "🚨 Smoke test failed on ${{ github.event.inputs.environment }}"
            }
```

## 출력 형식

```
💨 스모크 테스트 완료

환경: staging
URL: https://staging.example.com

헬스 체크:
✅ API Server: healthy
✅ Database: connected
✅ Cache: connected
✅ Queue: connected

인증:
✅ Login: working
✅ Protected routes: accessible
✅ Token refresh: working

API 엔드포인트:
✅ GET /api/users: 200 (45ms)
✅ GET /api/products: 200 (32ms)
✅ GET /api/orders: 200 (68ms)
✅ POST /api/orders: 201 (125ms)

UI:
✅ Home page: loads
✅ Login page: loads
✅ Navigation: works

결과:
✅ 18/18 passed
⏱️ Total: 12.3s

배포 상태: ✅ VERIFIED

생성된 파일:
- reports/smoke-test.json
- reports/smoke-test.html
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:npm run deploy",
        "command": "npm run test:smoke"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-regression` - 회귀 테스트
- `/test-canary` - 카나리 테스트
- `/devops-monitoring` - 모니터링
