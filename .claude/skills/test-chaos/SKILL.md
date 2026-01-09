---
name: test-chaos
description: "카오스 엔지니어링 테스트. 장애 주입, 복원력 테스트, 시스템 안정성 검증. Use for chaos engineering, fault injection, resilience testing. Keywords: chaos, fault-injection, resilience, failure, recovery."
---

# Chaos Test

카오스 엔지니어링을 통해 시스템 복원력을 테스트합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: chaos-designer
    trigger: 카오스 실험 설계 시
    role: 장애 시나리오 및 가설 설계

  - name: fault-injector
    trigger: 장애 주입 시
    role: 다양한 장애 유형 주입

  - name: recovery-monitor
    trigger: 복구 모니터링 시
    role: 시스템 복구 상태 모니터링
```

## 카오스 실험 프레임워크

### Chaos Toolkit

```yaml
# experiments/network-delay.yaml
version: 1.0.0
title: "Network Delay Resilience Test"
description: "Verify service handles network delays gracefully"

steady-state-hypothesis:
  title: "Application responds within SLA"
  probes:
    - name: "response-time-under-500ms"
      type: probe
      tolerance: 500
      provider:
        type: http
        url: "http://localhost:3000/api/health"
        timeout: 5

method:
  - type: action
    name: "inject-network-delay"
    provider:
      type: process
      path: "tc"
      arguments: "qdisc add dev eth0 root netem delay 200ms 50ms"
    pauses:
      after: 30

  - type: probe
    name: "check-response-time"
    provider:
      type: http
      url: "http://localhost:3000/api/users"
      timeout: 10

rollbacks:
  - type: action
    name: "remove-network-delay"
    provider:
      type: process
      path: "tc"
      arguments: "qdisc del dev eth0 root"
```

### 프로그래매틱 카오스 테스트

```typescript
// tests/chaos/networkChaos.test.ts
import { describe, it, expect, afterEach } from 'vitest';
import { ChaosMonkey } from '../utils/chaosMonkey';
import { HealthChecker } from '../utils/healthChecker';

describe('Network Chaos', () => {
  const chaos = new ChaosMonkey();
  const health = new HealthChecker('http://localhost:3000');

  afterEach(async () => {
    await chaos.cleanup();
  });

  describe('Network Latency', () => {
    it('should handle 200ms latency gracefully', async () => {
      // Given: Baseline check
      const baseline = await health.checkResponseTime('/api/users');
      expect(baseline).toBeLessThan(200);

      // When: Inject latency
      await chaos.injectNetworkLatency({
        delay: 200,
        jitter: 50,
        duration: 30000,
      });

      // Then: System still responds (with increased latency)
      const underChaos = await health.checkResponseTime('/api/users');
      expect(underChaos).toBeLessThan(1000); // Still under SLA

      // And: No errors
      const errorRate = await health.checkErrorRate('/api/users', 100);
      expect(errorRate).toBeLessThan(0.01);
    });
  });

  describe('Network Partition', () => {
    it('should failover to secondary database', async () => {
      // Given: Primary DB is healthy
      const primaryHealth = await health.checkDatabase('primary');
      expect(primaryHealth).toBe('healthy');

      // When: Partition primary DB
      await chaos.injectNetworkPartition({
        target: 'primary-db',
        duration: 60000,
      });

      // Then: System fails over to secondary
      await expect(health.waitForCondition(
        () => health.checkDatabase('secondary') === 'active',
        30000
      )).resolves.toBe(true);

      // And: Requests still succeed
      const response = await fetch('http://localhost:3000/api/users');
      expect(response.ok).toBe(true);
    });
  });
});
```

## 장애 유형

### 1. 네트워크 장애

```typescript
// Network chaos scenarios
const networkChaos = {
  latency: {
    description: '네트워크 지연',
    inject: async () => {
      await exec('tc qdisc add dev eth0 root netem delay 200ms');
    },
    cleanup: async () => {
      await exec('tc qdisc del dev eth0 root');
    },
  },

  packetLoss: {
    description: '패킷 손실',
    inject: async () => {
      await exec('tc qdisc add dev eth0 root netem loss 10%');
    },
  },

  partition: {
    description: '네트워크 분리',
    inject: async (target: string) => {
      await exec(`iptables -A INPUT -s ${target} -j DROP`);
    },
  },

  bandwidth: {
    description: '대역폭 제한',
    inject: async () => {
      await exec('tc qdisc add dev eth0 root tbf rate 1mbit burst 32kbit latency 400ms');
    },
  },
};
```

### 2. 리소스 장애

```typescript
// Resource chaos scenarios
const resourceChaos = {
  cpuStress: {
    description: 'CPU 과부하',
    inject: async () => {
      await exec('stress-ng --cpu 4 --timeout 60s');
    },
  },

  memoryStress: {
    description: '메모리 압박',
    inject: async () => {
      await exec('stress-ng --vm 2 --vm-bytes 80% --timeout 60s');
    },
  },

  diskFull: {
    description: '디스크 풀',
    inject: async () => {
      await exec('fallocate -l 10G /tmp/fill-disk');
    },
    cleanup: async () => {
      await exec('rm /tmp/fill-disk');
    },
  },

  ioBusy: {
    description: 'I/O 과부하',
    inject: async () => {
      await exec('stress-ng --io 4 --timeout 60s');
    },
  },
};
```

### 3. 애플리케이션 장애

```typescript
// Application chaos scenarios
const applicationChaos = {
  processKill: {
    description: '프로세스 종료',
    inject: async (processName: string) => {
      await exec(`pkill -f ${processName}`);
    },
  },

  containerRestart: {
    description: '컨테이너 재시작',
    inject: async (container: string) => {
      await exec(`docker restart ${container}`);
    },
  },

  dependencyFailure: {
    description: '의존성 서비스 장애',
    inject: async (service: string) => {
      await exec(`docker stop ${service}`);
    },
  },
};
```

## 카오스 실험 템플릿

```yaml
chaosExperiment:
  name: "Database Failover Test"
  description: "Verify automatic failover when primary DB fails"

  hypothesis:
    title: "Application maintains availability during DB failover"
    conditions:
      - "Response time under 2s during failover"
      - "Error rate under 5% during failover"
      - "Zero data loss"
      - "Failover completes within 30s"

  steadyState:
    - metric: responseTime
      endpoint: /api/users
      threshold: 200ms

    - metric: errorRate
      threshold: 0.1%

    - metric: dbConnection
      target: primary
      status: connected

  experiment:
    - step: "Start monitoring"
      action: startMetricsCollection

    - step: "Inject failure"
      action: killPrimaryDatabase
      wait: 5s

    - step: "Observe failover"
      duration: 60s
      observe:
        - responseTime
        - errorRate
        - activeDbNode

    - step: "Verify recovery"
      conditions:
        - dbSecondaryActive: true
        - responseTime: < 2000ms
        - errorRate: < 5%

  rollback:
    - restorePrimaryDatabase
    - verifyDataConsistency
```

## 출력 형식

```
🔥 카오스 테스트 완료

실험: Database Failover Test
기간: 5분

가설 검증:
✅ 응답 시간 2초 이내 유지
✅ 에러율 5% 미만
✅ 데이터 손실 없음
⚠️ Failover 시간: 35초 (목표: 30초)

타임라인:
00:00 - 정상 상태 확인
00:30 - Primary DB 종료
00:32 - 첫 번째 에러 감지
00:45 - Secondary DB 승격 시작
01:05 - Failover 완료
01:10 - 정상 응답 재개
05:00 - 실험 종료

메트릭:
┌─────────────────┬─────────┬─────────┬─────────┐
│ 메트릭          │ 장애 전 │ 장애 중 │ 복구 후 │
├─────────────────┼─────────┼─────────┼─────────┤
│ 응답 시간 (p95) │ 150ms   │ 1.2s    │ 180ms   │
│ 에러율          │ 0.1%    │ 3.5%    │ 0.2%    │
│ RPS             │ 250     │ 180     │ 245     │
└─────────────────┴─────────┴─────────┴─────────┘

권장사항:
⚠️ Failover 시간 개선 필요 (35초 → 30초)
💡 Health check 간격 단축 고려
💡 Connection pool 워밍업 최적화

생성된 파일:
- reports/chaos-experiment.md
- reports/chaos-timeline.json
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:chaos run",
        "command": "kubectl get pods -w"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-load` - 부하 테스트
- `/devops-monitoring` - 모니터링
- `/devops-disaster` - 재해 복구
