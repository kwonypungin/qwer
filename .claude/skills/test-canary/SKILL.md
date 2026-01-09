---
name: test-canary
description: "카나리 테스트 및 점진적 롤아웃 검증. 트래픽 분할, 메트릭 비교, 자동 롤백. Use for canary testing, gradual rollout, traffic splitting. Keywords: canary, rollout, traffic, ab-test, feature-flag, gradual."
---

# Canary Test

카나리 배포 및 점진적 롤아웃을 검증합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: canary-deployer
    trigger: 카나리 배포 시
    role: 트래픽 분할 및 점진적 롤아웃 관리

  - name: metrics-comparator
    trigger: 메트릭 비교 시
    role: 카나리 vs 프로덕션 메트릭 비교

  - name: rollback-controller
    trigger: 롤백 결정 시
    role: 자동/수동 롤백 제어
```

## 카나리 배포 전략

### 트래픽 분할 설정

```yaml
# canary-config.yaml
canary:
  name: "v2.5.0-canary"
  stages:
    - weight: 5%
      duration: 10m
      successCriteria:
        errorRate: < 1%
        p95Latency: < 500ms

    - weight: 25%
      duration: 30m
      successCriteria:
        errorRate: < 1%
        p95Latency: < 500ms

    - weight: 50%
      duration: 1h
      successCriteria:
        errorRate: < 0.5%
        p95Latency: < 400ms

    - weight: 100%
      successCriteria:
        errorRate: < 0.5%
        p95Latency: < 400ms

  autoRollback:
    enabled: true
    triggers:
      - errorRate: > 5%
      - p95Latency: > 1000ms
      - healthCheck: failing
```

### 카나리 테스트 실행

```typescript
// tests/canary/canary.test.ts
import { describe, it, expect, beforeAll } from 'vitest';
import { CanaryController } from '../utils/canaryController';
import { MetricsCollector } from '../utils/metricsCollector';

describe('Canary Deployment Tests', () => {
  let canary: CanaryController;
  let metrics: MetricsCollector;

  beforeAll(async () => {
    canary = new CanaryController({
      production: 'https://api.example.com',
      canary: 'https://canary.api.example.com',
    });
    metrics = new MetricsCollector();
  });

  describe('Stage 1: 5% Traffic', () => {
    beforeAll(async () => {
      await canary.setWeight(5);
      await sleep(60000); // 1분 대기
    });

    it('should have acceptable error rate', async () => {
      const canaryMetrics = await metrics.getErrorRate('canary', '5m');
      const prodMetrics = await metrics.getErrorRate('production', '5m');

      expect(canaryMetrics.errorRate).toBeLessThan(1);
      expect(canaryMetrics.errorRate).toBeLessThan(prodMetrics.errorRate * 2);
    });

    it('should have acceptable latency', async () => {
      const canaryP95 = await metrics.getP95Latency('canary', '5m');
      const prodP95 = await metrics.getP95Latency('production', '5m');

      expect(canaryP95).toBeLessThan(500);
      expect(canaryP95).toBeLessThan(prodP95 * 1.2);
    });

    it('should handle same throughput', async () => {
      const canaryRPS = await metrics.getRPS('canary', '5m');
      const expectedRPS = (await metrics.getTotalRPS('5m')) * 0.05;

      expect(canaryRPS).toBeCloseTo(expectedRPS, -1);
    });
  });

  describe('Stage 2: 25% Traffic', () => {
    beforeAll(async () => {
      await canary.setWeight(25);
      await sleep(60000);
    });

    it('should maintain error rate at higher load', async () => {
      const canaryMetrics = await metrics.getErrorRate('canary', '5m');
      expect(canaryMetrics.errorRate).toBeLessThan(1);
    });

    it('should maintain latency at higher load', async () => {
      const canaryP95 = await metrics.getP95Latency('canary', '5m');
      expect(canaryP95).toBeLessThan(500);
    });
  });
});
```

### 메트릭 비교

```typescript
// tests/canary/metrics-comparison.ts
interface CanaryMetrics {
  errorRate: number;
  p50Latency: number;
  p95Latency: number;
  p99Latency: number;
  successRate: number;
  rps: number;
}

async function compareMetrics(
  duration: string
): Promise<{ pass: boolean; details: string[] }> {
  const production = await getMetrics('production', duration);
  const canary = await getMetrics('canary', duration);

  const details: string[] = [];
  let pass = true;

  // 에러율 비교
  const errorRateDiff = canary.errorRate - production.errorRate;
  if (errorRateDiff > 0.5) {
    pass = false;
    details.push(
      `❌ Error rate: canary ${canary.errorRate}% vs prod ${production.errorRate}% (+${errorRateDiff}%)`
    );
  } else {
    details.push(
      `✅ Error rate: canary ${canary.errorRate}% vs prod ${production.errorRate}%`
    );
  }

  // 지연시간 비교
  const latencyDiff = ((canary.p95Latency - production.p95Latency) / production.p95Latency) * 100;
  if (latencyDiff > 20) {
    pass = false;
    details.push(
      `❌ P95 Latency: canary ${canary.p95Latency}ms vs prod ${production.p95Latency}ms (+${latencyDiff.toFixed(1)}%)`
    );
  } else {
    details.push(
      `✅ P95 Latency: canary ${canary.p95Latency}ms vs prod ${production.p95Latency}ms`
    );
  }

  return { pass, details };
}
```

### 자동 롤백 로직

```typescript
// scripts/canary-monitor.ts
class CanaryMonitor {
  private rollbackTriggered = false;

  async monitor(config: CanaryConfig): Promise<void> {
    const interval = setInterval(async () => {
      if (this.rollbackTriggered) {
        clearInterval(interval);
        return;
      }

      const metrics = await this.collectMetrics();

      // 롤백 조건 확인
      if (this.shouldRollback(metrics, config)) {
        await this.triggerRollback();
        this.rollbackTriggered = true;
      }

      // 성공 조건 확인
      if (this.shouldPromote(metrics, config)) {
        await this.promoteToNextStage();
      }
    }, 10000); // 10초마다 확인
  }

  private shouldRollback(
    metrics: CanaryMetrics,
    config: CanaryConfig
  ): boolean {
    const triggers = config.autoRollback.triggers;

    if (metrics.errorRate > triggers.errorRate) {
      console.log(`🚨 Rollback triggered: Error rate ${metrics.errorRate}%`);
      return true;
    }

    if (metrics.p95Latency > triggers.p95Latency) {
      console.log(`🚨 Rollback triggered: P95 ${metrics.p95Latency}ms`);
      return true;
    }

    return false;
  }

  private async triggerRollback(): Promise<void> {
    console.log('🔄 Rolling back canary deployment...');

    await fetch('/api/deploy/rollback', {
      method: 'POST',
      body: JSON.stringify({ reason: 'Auto-rollback triggered' }),
    });

    // 알림 발송
    await sendSlackNotification({
      channel: '#deployments',
      text: '🚨 Canary deployment rolled back automatically',
    });
  }
}
```

## 기능 플래그 카나리

```typescript
// tests/canary/feature-flag.test.ts
describe('Feature Flag Canary', () => {
  const featureFlag = 'new-checkout-flow';

  it('should gradually rollout feature', async () => {
    // 1% 시작
    await setFeatureFlagPercentage(featureFlag, 1);

    // 사용자 분포 확인
    const responses = await Promise.all(
      Array(1000).fill(null).map(() =>
        fetch('/api/checkout', { headers: { 'X-User-ID': randomUserId() } })
      )
    );

    const newFlowCount = responses.filter(r =>
      r.headers.get('X-Feature-Variant') === 'new'
    ).length;

    expect(newFlowCount).toBeGreaterThan(5);   // 최소 0.5%
    expect(newFlowCount).toBeLessThan(20);     // 최대 2%
  });

  it('should compare conversion rates', async () => {
    const controlConversion = await getConversionRate('control');
    const treatmentConversion = await getConversionRate('treatment');

    // 전환율이 크게 떨어지지 않아야 함
    expect(treatmentConversion).toBeGreaterThan(controlConversion * 0.9);
  });
});
```

## 출력 형식

```
🐤 카나리 테스트 완료

배포: v2.5.0-canary
현재 단계: Stage 2 (25% 트래픽)

메트릭 비교:
┌─────────────────┬────────────┬────────────┬──────────┐
│ 메트릭          │ Production │ Canary     │ 차이     │
├─────────────────┼────────────┼────────────┼──────────┤
│ Error Rate      │ 0.12%      │ 0.15%      │ +0.03%   │
│ P50 Latency     │ 45ms       │ 48ms       │ +6.7%    │
│ P95 Latency     │ 120ms      │ 135ms      │ +12.5%   │
│ P99 Latency     │ 250ms      │ 280ms      │ +12.0%   │
│ Success Rate    │ 99.88%     │ 99.85%     │ -0.03%   │
│ RPS             │ 850        │ 283        │ ~25%     │
└─────────────────┴────────────┴────────────┴──────────┘

성공 기준:
✅ Error Rate < 1%: 0.15% (통과)
✅ P95 Latency < 500ms: 135ms (통과)
✅ 상대적 차이 < 20%: 12.5% (통과)

롤아웃 진행:
Stage 1 (5%): ✅ 완료
Stage 2 (25%): ✅ 진행 중 (15분 남음)
Stage 3 (50%): ⏳ 대기
Stage 4 (100%): ⏳ 대기

자동 롤백: 활성화됨
다음 평가: 5분 후

생성된 파일:
- reports/canary-metrics.json
- reports/canary-comparison.html
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:kubectl apply",
        "command": "npm run test:canary:quick"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-smoke` - 스모크 테스트
- `/devops-scaling` - 스케일링 전략
- `/devops-monitoring` - 모니터링
