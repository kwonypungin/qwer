---
name: test-performance
description: "성능 테스트 작성 및 실행. 응답 시간, 처리량 측정, 성능 회귀 감지. Use for performance testing, response time analysis. Keywords: performance, response-time, throughput, latency, lighthouse."
---

# Performance Test

애플리케이션 성능을 테스트하고 회귀를 감지합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: performance-test-runner
    trigger: 성능 테스트 실행 시
    role: 성능 테스트 실행 및 메트릭 수집

  - name: performance-analyzer
    trigger: 결과 분석 시
    role: 성능 데이터 분석 및 병목점 식별

  - name: regression-detector
    trigger: 회귀 감지 시
    role: 이전 결과와 비교하여 성능 회귀 감지
```

## Web Performance (Lighthouse)

### Playwright + Lighthouse

```typescript
// e2e/performance/lighthouse.spec.ts
import { test, expect } from '@playwright/test';
import { playAudit } from 'playwright-lighthouse';

test.describe('Lighthouse Performance', () => {
  test('home page meets performance thresholds', async ({ page }) => {
    await page.goto('/');

    const result = await playAudit({
      page,
      thresholds: {
        performance: 90,
        accessibility: 90,
        'best-practices': 90,
        seo: 90,
        pwa: 50,
      },
      port: 9222,
    });

    expect(result.lhr.categories.performance.score * 100).toBeGreaterThanOrEqual(90);
  });
});
```

### Core Web Vitals 테스트

```typescript
// e2e/performance/web-vitals.spec.ts
import { test, expect } from '@playwright/test';

test.describe('Core Web Vitals', () => {
  test('LCP should be under 2.5s', async ({ page }) => {
    await page.goto('/');

    const lcp = await page.evaluate(() => {
      return new Promise((resolve) => {
        new PerformanceObserver((entryList) => {
          const entries = entryList.getEntries();
          resolve(entries[entries.length - 1].startTime);
        }).observe({ type: 'largest-contentful-paint', buffered: true });

        setTimeout(() => resolve(null), 10000);
      });
    });

    expect(lcp).toBeLessThan(2500);
  });

  test('FID should be under 100ms', async ({ page }) => {
    await page.goto('/');

    // 인터랙션 시뮬레이션
    const button = page.getByRole('button').first();
    await button.click();

    const fid = await page.evaluate(() => {
      return new Promise((resolve) => {
        new PerformanceObserver((entryList) => {
          const entries = entryList.getEntries();
          if (entries.length > 0) {
            resolve(entries[0].processingStart - entries[0].startTime);
          }
        }).observe({ type: 'first-input', buffered: true });

        setTimeout(() => resolve(0), 5000);
      });
    });

    expect(fid).toBeLessThan(100);
  });

  test('CLS should be under 0.1', async ({ page }) => {
    await page.goto('/');
    await page.waitForLoadState('networkidle');

    const cls = await page.evaluate(() => {
      return new Promise((resolve) => {
        let clsValue = 0;
        new PerformanceObserver((entryList) => {
          for (const entry of entryList.getEntries()) {
            if (!entry.hadRecentInput) {
              clsValue += entry.value;
            }
          }
        }).observe({ type: 'layout-shift', buffered: true });

        setTimeout(() => resolve(clsValue), 5000);
      });
    });

    expect(cls).toBeLessThan(0.1);
  });
});
```

## API 성능 테스트

### 응답 시간 테스트

```typescript
// tests/performance/api.perf.ts
import { describe, it, expect } from 'vitest';
import request from 'supertest';
import { app } from '../../src/app';

describe('API Performance', () => {
  const samples = 100;
  const maxAvgResponseTime = 200; // ms
  const maxP95ResponseTime = 500; // ms

  it(`GET /api/users should respond under ${maxAvgResponseTime}ms average`, async () => {
    const times: number[] = [];

    for (let i = 0; i < samples; i++) {
      const start = performance.now();
      await request(app).get('/api/users').expect(200);
      times.push(performance.now() - start);
    }

    const avg = times.reduce((a, b) => a + b) / times.length;
    const sorted = times.sort((a, b) => a - b);
    const p95 = sorted[Math.floor(samples * 0.95)];

    console.log(`Average: ${avg.toFixed(2)}ms, P95: ${p95.toFixed(2)}ms`);

    expect(avg).toBeLessThan(maxAvgResponseTime);
    expect(p95).toBeLessThan(maxP95ResponseTime);
  });

  it('POST /api/orders should handle concurrent requests', async () => {
    const concurrency = 10;
    const requests = Array(concurrency).fill(null).map(() =>
      request(app)
        .post('/api/orders')
        .send({ items: [{ productId: '1', quantity: 1 }] })
    );

    const start = performance.now();
    const responses = await Promise.all(requests);
    const duration = performance.now() - start;

    const successCount = responses.filter(r => r.status === 201).length;

    expect(successCount).toBe(concurrency);
    expect(duration).toBeLessThan(2000); // 2초 이내
  });
});
```

### 부하 테스트 (Autocannon)

```typescript
// scripts/load-test.ts
import autocannon from 'autocannon';

async function runLoadTest() {
  const result = await autocannon({
    url: 'http://localhost:3000/api/users',
    connections: 100,
    duration: 30,
    pipelining: 10,
    headers: {
      'Authorization': 'Bearer test-token',
    },
  });

  console.log('=== Load Test Results ===');
  console.log(`Requests/sec: ${result.requests.average}`);
  console.log(`Latency Avg: ${result.latency.average}ms`);
  console.log(`Latency P99: ${result.latency.p99}ms`);
  console.log(`Errors: ${result.errors}`);
  console.log(`Timeouts: ${result.timeouts}`);

  // 성능 기준 검증
  if (result.requests.average < 1000) {
    console.error('FAIL: RPS below threshold (1000)');
    process.exit(1);
  }

  if (result.latency.p99 > 500) {
    console.error('FAIL: P99 latency above threshold (500ms)');
    process.exit(1);
  }
}

runLoadTest();
```

## 성능 회귀 감지

```yaml
performanceBaseline:
  api:
    'GET /api/users':
      avgResponseTime: 45ms
      p95ResponseTime: 120ms
      maxRPS: 2500

    'POST /api/orders':
      avgResponseTime: 85ms
      p95ResponseTime: 250ms
      maxRPS: 1000

  frontend:
    '/':
      lcp: 1.2s
      fid: 50ms
      cls: 0.05
      lighthouse: 92

    '/dashboard':
      lcp: 1.8s
      fid: 80ms
      cls: 0.08
      lighthouse: 85

regressionThreshold: 10%  # 10% 이상 저하 시 실패
```

## 출력 형식

```
⚡ 성능 테스트 완료

API 성능:
┌───────────────────┬─────────┬─────────┬─────────┐
│ Endpoint          │ Avg     │ P95     │ RPS     │
├───────────────────┼─────────┼─────────┼─────────┤
│ GET /api/users    │ 42ms    │ 115ms   │ 2,650   │
│ POST /api/orders  │ 88ms    │ 245ms   │ 980     │
│ GET /api/products │ 35ms    │ 95ms    │ 3,200   │
└───────────────────┴─────────┴─────────┴─────────┘

Web Vitals:
┌─────────────┬─────────┬─────────┬─────────┐
│ Page        │ LCP     │ FID     │ CLS     │
├─────────────┼─────────┼─────────┼─────────┤
│ /           │ 1.1s    │ 45ms    │ 0.04    │
│ /dashboard  │ 1.7s    │ 72ms    │ 0.06    │
└─────────────┴─────────┴─────────┴─────────┘

Lighthouse 점수:
- Home: 94/100 ✅
- Dashboard: 87/100 ✅

회귀 감지:
⚠️ POST /api/orders P95 +12% (245ms vs 220ms baseline)

생성된 파일:
- reports/performance.html
- reports/lighthouse.html
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:npm run build",
        "command": "npm run test:perf"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-load` - 부하 테스트
- `/code-benchmark` - 코드 벤치마크
- `/optimize` - 성능 최적화
