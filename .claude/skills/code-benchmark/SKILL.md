---
name: code-benchmark
description: "코드 성능 벤치마크. 함수 실행 시간, 메모리 사용량, 비교 분석. Use for performance benchmarking, timing analysis. Keywords: benchmark, performance, timing, ops-per-sec, comparison."
---

# Code Benchmark

코드 성능을 벤치마크하고 최적화 기회를 식별합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: benchmark-runner
    trigger: 벤치마크 실행 시
    role: 벤치마크 테스트 실행 및 측정

  - name: performance-analyzer
    trigger: 결과 분석 시
    role: 성능 데이터 분석 및 병목점 식별

  - name: optimization-advisor
    trigger: 최적화 제안 시
    role: 성능 개선 방안 제시
```

## 벤치마크 프레임워크

### Vitest Benchmark

```typescript
// benchmarks/array.bench.ts
import { bench, describe } from 'vitest';

describe('Array operations', () => {
  const array = Array.from({ length: 10000 }, (_, i) => i);

  bench('for loop', () => {
    let sum = 0;
    for (let i = 0; i < array.length; i++) {
      sum += array[i];
    }
  });

  bench('forEach', () => {
    let sum = 0;
    array.forEach(n => sum += n);
  });

  bench('reduce', () => {
    array.reduce((a, b) => a + b, 0);
  });

  bench('for...of', () => {
    let sum = 0;
    for (const n of array) {
      sum += n;
    }
  });
});
```

### Benchmark.js

```typescript
// benchmarks/sort.bench.ts
import Benchmark from 'benchmark';

const suite = new Benchmark.Suite();

const data = Array.from({ length: 1000 }, () => Math.random());

suite
  .add('Array.sort()', () => {
    [...data].sort((a, b) => a - b);
  })
  .add('Quick Sort (custom)', () => {
    quickSort([...data]);
  })
  .add('Merge Sort (custom)', () => {
    mergeSort([...data]);
  })
  .on('cycle', (event) => {
    console.log(String(event.target));
  })
  .on('complete', function() {
    console.log('Fastest: ' + this.filter('fastest').map('name'));
  })
  .run({ async: true });
```

## 벤치마크 결과 형식

```yaml
benchmarkResults:
  metadata:
    date: '2025-01-10'
    node: 'v20.10.0'
    platform: 'darwin arm64'
    iterations: 1000

  suites:
    - name: 'Array operations'
      benchmarks:
        - name: 'for loop'
          opsPerSec: 45000
          marginOfError: '±1.2%'
          samples: 95
          fastest: true

        - name: 'forEach'
          opsPerSec: 38000
          marginOfError: '±0.8%'
          samples: 92
          slowdown: '15% slower'

        - name: 'reduce'
          opsPerSec: 35000
          marginOfError: '±1.5%'
          samples: 88
          slowdown: '22% slower'

        - name: 'for...of'
          opsPerSec: 42000
          marginOfError: '±0.9%'
          samples: 94
          slowdown: '7% slower'

    - name: 'String concatenation'
      benchmarks:
        - name: 'Template literals'
          opsPerSec: 2500000
          fastest: true

        - name: 'String +'
          opsPerSec: 2400000
          slowdown: '4% slower'

        - name: 'Array.join'
          opsPerSec: 1800000
          slowdown: '28% slower'
```

## 비교 벤치마크

```yaml
comparison:
  title: 'JSON vs MessagePack'

  scenarios:
    - name: 'Small object (1KB)'
      json:
        serialize: '850 μs'
        deserialize: '420 μs'
        size: '1,024 bytes'
      msgpack:
        serialize: '320 μs'
        deserialize: '180 μs'
        size: '756 bytes'
      winner: 'MessagePack'
      improvement: '62% faster, 26% smaller'

    - name: 'Large object (1MB)'
      json:
        serialize: '85 ms'
        deserialize: '42 ms'
        size: '1,048,576 bytes'
      msgpack:
        serialize: '32 ms'
        deserialize: '18 ms'
        size: '786,432 bytes'
      winner: 'MessagePack'
      improvement: '62% faster, 25% smaller'
```

## 메모리 벤치마크

```typescript
// benchmarks/memory.bench.ts
import { performance } from 'perf_hooks';

interface MemoryBenchmark {
  name: string;
  heapUsed: number;
  heapTotal: number;
  external: number;
  duration: number;
}

async function benchmarkMemory(
  name: string,
  fn: () => void
): Promise<MemoryBenchmark> {
  global.gc?.(); // 가비지 컬렉션 (--expose-gc 필요)

  const before = process.memoryUsage();
  const start = performance.now();

  fn();

  const duration = performance.now() - start;
  const after = process.memoryUsage();

  return {
    name,
    heapUsed: after.heapUsed - before.heapUsed,
    heapTotal: after.heapTotal - before.heapTotal,
    external: after.external - before.external,
    duration,
  };
}
```

## 출력 형식

```
⚡ 벤치마크 완료

환경:
- Node.js: v20.10.0
- Platform: darwin arm64
- Iterations: 1000

결과:

📊 Array operations
┌─────────────┬──────────────┬──────────┬─────────┐
│ Name        │ ops/sec      │ Margin   │ Rank    │
├─────────────┼──────────────┼──────────┼─────────┤
│ for loop    │ 45,000       │ ±1.2%    │ 🥇      │
│ for...of    │ 42,000       │ ±0.9%    │ 🥈 -7%  │
│ forEach     │ 38,000       │ ±0.8%    │ 🥉 -15% │
│ reduce      │ 35,000       │ ±1.5%    │    -22% │
└─────────────┴──────────────┴──────────┴─────────┘

📊 String concatenation
┌──────────────────┬──────────────┬─────────┐
│ Name             │ ops/sec      │ Rank    │
├──────────────────┼──────────────┼─────────┤
│ Template literal │ 2,500,000    │ 🥇      │
│ String +         │ 2,400,000    │ 🥈 -4%  │
│ Array.join       │ 1,800,000    │    -28% │
└──────────────────┴──────────────┴─────────┘

권장 사항:
1. 대용량 배열 순회: for loop 사용
2. 문자열 연결: Template literals 사용
3. 직렬화: MessagePack 고려 (62% 빠름)

생성된 파일:
- benchmarks/results.json
- reports/benchmark-report.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.bench.ts",
        "command": "npx vitest bench --run"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-profiler` - 프로파일링
- `/code-memory` - 메모리 분석
- `/optimize` - 성능 최적화
