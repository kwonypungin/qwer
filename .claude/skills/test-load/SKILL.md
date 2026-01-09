---
name: test-load
description: "부하 테스트 작성 및 실행. k6, Artillery, Locust 지원, 스트레스 테스트, 용량 계획. Use for load testing, stress testing, capacity planning. Keywords: load, stress, k6, artillery, locust, concurrent, throughput."
---

# Load Test

부하 테스트를 실행하여 시스템 용량과 한계를 파악합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: load-test-designer
    trigger: 테스트 설계 시
    role: 부하 시나리오 및 워크로드 설계

  - name: load-test-runner
    trigger: 테스트 실행 시
    role: 부하 테스트 실행 및 모니터링

  - name: capacity-analyzer
    trigger: 용량 분석 시
    role: 시스템 용량 및 확장성 분석
```

## k6 (권장)

### 기본 부하 테스트

```javascript
// load-tests/basic.js
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

// Custom metrics
const errorRate = new Rate('errors');
const responseTime = new Trend('response_time');

export const options = {
  stages: [
    { duration: '1m', target: 50 },   // Ramp up
    { duration: '3m', target: 50 },   // Stay at 50 users
    { duration: '1m', target: 100 },  // Ramp up more
    { duration: '3m', target: 100 },  // Stay at 100 users
    { duration: '1m', target: 0 },    // Ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<500'],  // 95% 요청이 500ms 이내
    http_req_failed: ['rate<0.01'],    // 에러율 1% 미만
    errors: ['rate<0.01'],
  },
};

const BASE_URL = __ENV.BASE_URL || 'http://localhost:3000';

export default function() {
  // GET request
  const getRes = http.get(`${BASE_URL}/api/users`);
  check(getRes, {
    'GET status is 200': (r) => r.status === 200,
    'GET response time < 500ms': (r) => r.timings.duration < 500,
  });
  errorRate.add(getRes.status !== 200);
  responseTime.add(getRes.timings.duration);

  sleep(1);

  // POST request
  const payload = JSON.stringify({
    name: `User ${__VU}`,
    email: `user${__VU}@example.com`,
  });

  const postRes = http.post(`${BASE_URL}/api/users`, payload, {
    headers: { 'Content-Type': 'application/json' },
  });

  check(postRes, {
    'POST status is 201': (r) => r.status === 201,
  });
  errorRate.add(postRes.status !== 201);

  sleep(1);
}
```

### 스트레스 테스트

```javascript
// load-tests/stress.js
export const options = {
  stages: [
    { duration: '2m', target: 100 },   // Below normal load
    { duration: '5m', target: 100 },
    { duration: '2m', target: 200 },   // Normal load
    { duration: '5m', target: 200 },
    { duration: '2m', target: 300 },   // Around breaking point
    { duration: '5m', target: 300 },
    { duration: '2m', target: 400 },   // Beyond breaking point
    { duration: '5m', target: 400 },
    { duration: '10m', target: 0 },    // Recovery
  ],
  thresholds: {
    http_req_duration: ['p(99)<1500'],
    http_req_failed: ['rate<0.05'],
  },
};
```

### 스파이크 테스트

```javascript
// load-tests/spike.js
export const options = {
  stages: [
    { duration: '10s', target: 100 },  // Below normal
    { duration: '1m', target: 100 },
    { duration: '10s', target: 1400 }, // Spike to 1400 users
    { duration: '3m', target: 1400 },  // Stay at 1400
    { duration: '10s', target: 100 },  // Scale down
    { duration: '3m', target: 100 },
    { duration: '10s', target: 0 },
  ],
};
```

### 지속성 테스트 (Soak Test)

```javascript
// load-tests/soak.js
export const options = {
  stages: [
    { duration: '5m', target: 100 },   // Ramp up
    { duration: '8h', target: 100 },   // Stay for 8 hours
    { duration: '5m', target: 0 },     // Ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<500'],
    http_req_failed: ['rate<0.01'],
  },
};
```

### 시나리오 기반 테스트

```javascript
// load-tests/scenarios.js
import http from 'k6/http';
import { sleep, group } from 'k6';

export const options = {
  scenarios: {
    browse_products: {
      executor: 'constant-vus',
      vus: 50,
      duration: '5m',
      exec: 'browseProducts',
    },
    checkout_flow: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages: [
        { duration: '2m', target: 20 },
        { duration: '3m', target: 20 },
      ],
      exec: 'checkoutFlow',
    },
    api_heavy: {
      executor: 'constant-arrival-rate',
      rate: 100,
      timeUnit: '1s',
      duration: '5m',
      preAllocatedVUs: 50,
      maxVUs: 100,
      exec: 'apiRequests',
    },
  },
};

export function browseProducts() {
  group('Browse Products', () => {
    http.get(`${BASE_URL}/api/products`);
    sleep(2);
    http.get(`${BASE_URL}/api/products/1`);
    sleep(3);
  });
}

export function checkoutFlow() {
  group('Checkout', () => {
    http.post(`${BASE_URL}/api/cart`, JSON.stringify({ productId: '1' }));
    sleep(1);
    http.post(`${BASE_URL}/api/checkout`, JSON.stringify({ paymentMethod: 'card' }));
    sleep(2);
  });
}

export function apiRequests() {
  http.get(`${BASE_URL}/api/users`);
}
```

## Artillery

```yaml
# artillery/config.yml
config:
  target: "http://localhost:3000"
  phases:
    - duration: 60
      arrivalRate: 10
      name: "Warm up"
    - duration: 120
      arrivalRate: 50
      name: "Ramp up"
    - duration: 300
      arrivalRate: 100
      name: "Sustained load"
  plugins:
    expect: {}

scenarios:
  - name: "User journey"
    weight: 70
    flow:
      - get:
          url: "/api/users"
          expect:
            - statusCode: 200
            - contentType: application/json
      - think: 1
      - post:
          url: "/api/users"
          json:
            name: "Test User"
            email: "test@example.com"
          expect:
            - statusCode: 201

  - name: "API stress"
    weight: 30
    flow:
      - loop:
        - get:
            url: "/api/products"
        count: 10
```

## 결과 분석

```yaml
loadTestResults:
  summary:
    duration: 10m
    totalRequests: 125000
    successRate: 99.2%
    errorRate: 0.8%

  throughput:
    average: 208.3 req/s
    peak: 450 req/s
    min: 85 req/s

  latency:
    average: 125ms
    p50: 95ms
    p90: 220ms
    p95: 350ms
    p99: 680ms
    max: 2.5s

  errors:
    timeout: 450
    http5xx: 150
    connectionRefused: 50

  breakingPoint:
    concurrentUsers: 320
    rps: 380
    latencyP95: 1.2s
```

## 출력 형식

```
🏋️ 부하 테스트 완료

테스트 유형: Stress Test
기간: 30분

처리량:
- 평균 RPS: 208.3
- 최대 RPS: 450
- 총 요청: 125,000

응답 시간:
┌─────────┬─────────┐
│ 백분위  │ 시간    │
├─────────┼─────────┤
│ p50     │ 95ms    │
│ p90     │ 220ms   │
│ p95     │ 350ms   │
│ p99     │ 680ms   │
│ max     │ 2.5s    │
└─────────┴─────────┘

에러:
- Timeout: 450 (0.36%)
- HTTP 5xx: 150 (0.12%)
- Connection Refused: 50 (0.04%)
- 총 에러율: 0.52%

Breaking Point:
- 동시 사용자: 320명
- RPS: 380
- P95 Latency: 1.2s

권장사항:
⚠️ 300명 초과 시 응답 시간 급격히 증가
💡 Connection Pool 확장 권장
💡 캐싱 전략 검토 필요

생성된 파일:
- reports/load-test.html
- reports/load-test.json
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Bash:k6 run",
        "command": "docker-compose up -d"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-performance` - 성능 테스트
- `/test-chaos` - 카오스 테스트
- `/devops-scaling` - 스케일링 전략
