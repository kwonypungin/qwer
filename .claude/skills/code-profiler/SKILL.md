---
name: code-profiler
description: "런타임 프로파일링. CPU 프로파일, 콜 스택 분석, 병목점 식별. Use for profiling, CPU analysis, bottleneck detection. Keywords: profile, cpu, flame-graph, call-stack, bottleneck."
---

# Code Profiler

런타임 프로파일링으로 성능 병목점을 식별합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: profile-runner
    trigger: 프로파일링 실행 시
    role: CPU/메모리 프로파일 수집

  - name: flame-graph-generator
    trigger: 플레임 그래프 생성 시
    role: 콜 스택 시각화

  - name: bottleneck-analyzer
    trigger: 병목점 분석 시
    role: 핫스팟 식별 및 최적화 제안
```

## 프로파일링 방법

### 1. Node.js Inspector

```bash
# CPU 프로파일 수집
node --cpu-prof --cpu-prof-interval=100 app.js

# 힙 스냅샷
node --heap-prof app.js
```

### 2. Chrome DevTools Protocol

```typescript
// profiler.ts
import { Session } from 'inspector';
import { writeFileSync } from 'fs';

const session = new Session();
session.connect();

export async function profileCPU(
  duration: number,
  fn: () => Promise<void>
): Promise<void> {
  session.post('Profiler.enable');
  session.post('Profiler.start');

  await fn();

  session.post('Profiler.stop', (err, { profile }) => {
    writeFileSync('profile.cpuprofile', JSON.stringify(profile));
  });
}
```

### 3. 0x (Flame Graph)

```bash
# 플레임 그래프 생성
npx 0x app.js

# 특정 기간 프로파일링
npx 0x --collect-only app.js
```

## 프로파일 분석

### CPU 프로파일

```yaml
cpuProfile:
  duration: 10.5s
  samples: 10500

  hotFunctions:
    - function: 'processOrder'
      file: 'src/services/OrderService.ts'
      line: 45
      selfTime: 2.3s
      totalTime: 4.5s
      percentage: 43%
      calls: 1500

    - function: 'JSON.parse'
      file: '<native>'
      selfTime: 1.8s
      totalTime: 1.8s
      percentage: 17%
      calls: 45000

    - function: 'validateSchema'
      file: 'src/utils/validator.ts'
      line: 23
      selfTime: 1.2s
      totalTime: 2.1s
      percentage: 20%
      calls: 3000

  callTree:
    - name: 'main'
      selfTime: 0.1s
      children:
        - name: 'handleRequest'
          selfTime: 0.2s
          children:
            - name: 'processOrder'
              selfTime: 2.3s
              children:
                - name: 'validateSchema'
                  selfTime: 1.2s
```

### 플레임 그래프 해석

```
플레임 그래프 구조:
┌─────────────────────────────────────────────────────────────┐
│                        main (100%)                          │
├─────────────────────────────────────────────────────────────┤
│     handleRequest (95%)           │    other (5%)           │
├───────────────────────────────────┤                         │
│  processOrder (43%)  │ dbQuery (35%) │ respond (17%)        │
├──────────────────────┤────────────────┤                     │
│ validate │ calculate │ connect │ exec │                     │
│  (20%)   │   (15%)   │  (8%)   │ (27%)│                     │
└──────────────────────┴────────────────┴─────────────────────┘

해석:
- 넓을수록: CPU 시간 많이 사용
- 높을수록: 콜 스택 깊음
- 가장 넓은 바닥: 최적화 대상
```

### 병목점 분석

```yaml
bottlenecks:
  critical:
    - location: 'processOrder'
      type: 'CPU-bound'
      impact: 43%
      cause: '복잡한 비즈니스 로직'
      suggestion: |
        - 캐싱 도입
        - 알고리즘 최적화
        - 비동기 처리 고려

    - location: 'JSON.parse'
      type: 'Parsing overhead'
      impact: 17%
      cause: '빈번한 JSON 파싱'
      suggestion: |
        - 스트리밍 파서 사용
        - MessagePack 고려
        - 파싱 결과 캐싱

  moderate:
    - location: 'validateSchema'
      type: 'Validation overhead'
      impact: 20%
      cause: '반복적인 스키마 검증'
      suggestion: |
        - 컴파일된 검증기 사용 (Ajv)
        - 검증 결과 캐싱
```

## 최적화 전후 비교

```yaml
optimization:
  before:
    function: 'processOrder'
    avgTime: 45ms
    p95: 120ms
    p99: 250ms

  after:
    function: 'processOrder'
    avgTime: 12ms
    p95: 28ms
    p99: 45ms

  improvement:
    avgTime: '73% faster'
    p95: '77% faster'
    p99: '82% faster'

  changes:
    - 'Added result caching'
    - 'Replaced JSON.parse with streaming'
    - 'Pre-compiled Ajv validators'
```

## 출력 형식

```
🔍 프로파일링 완료

프로파일 기간: 10.5초
샘플 수: 10,500

CPU 핫스팟 (상위 5개):
┌────┬─────────────────┬──────────┬─────────┐
│ #  │ Function        │ Self Time│ Total % │
├────┼─────────────────┼──────────┼─────────┤
│ 1  │ processOrder    │ 2.3s     │ 43%     │
│ 2  │ validateSchema  │ 1.2s     │ 20%     │
│ 3  │ JSON.parse      │ 1.8s     │ 17%     │
│ 4  │ dbQuery         │ 0.9s     │ 9%      │
│ 5  │ formatResponse  │ 0.5s     │ 5%      │
└────┴─────────────────┴──────────┴─────────┘

병목점 분석:
❌ [Critical] processOrder - CPU-bound (43%)
⚠️ [Moderate] validateSchema - 반복 검증 (20%)
⚠️ [Moderate] JSON.parse - 파싱 오버헤드 (17%)

권장 최적화:
1. processOrder 캐싱 도입
2. Ajv 컴파일된 검증기 사용
3. 스트리밍 JSON 파서 적용

예상 개선: 60-70% 성능 향상

생성된 파일:
- profiles/cpu-profile.cpuprofile
- profiles/flame-graph.html
- reports/profiling-analysis.md
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Bash:npm run profile",
        "command": "echo 'Starting profiler...'"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-benchmark` - 벤치마크
- `/code-memory` - 메모리 분석
- `/optimize` - 성능 최적화
