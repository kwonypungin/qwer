---
name: code-memory
description: "메모리 사용량 분석. 힙 스냅샷, 메모리 누수 탐지, GC 분석. Use for memory analysis, leak detection. Keywords: memory, heap, leak, gc, snapshot, allocation."
---

# Memory Analyzer

메모리 사용 패턴을 분석하고 누수를 탐지합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: heap-analyzer
    trigger: 힙 분석 시
    role: 힙 스냅샷 분석 및 객체 추적

  - name: leak-detector
    trigger: 누수 탐지 시
    role: 메모리 누수 패턴 식별

  - name: gc-analyzer
    trigger: GC 분석 시
    role: 가비지 컬렉션 패턴 분석
```

## 메모리 분석 방법

### 1. 힙 스냅샷

```typescript
// memory-utils.ts
import v8 from 'v8';
import fs from 'fs';

export function takeHeapSnapshot(filename: string): void {
  const snapshotStream = v8.writeHeapSnapshot(filename);
  console.log(`Heap snapshot written to ${snapshotStream}`);
}

export function getHeapStatistics(): v8.HeapInfo {
  return v8.getHeapStatistics();
}

export function getHeapSpaceStatistics(): v8.HeapSpaceInfo[] {
  return v8.getHeapSpaceStatistics();
}
```

### 2. 메모리 사용량 추적

```typescript
// memory-tracker.ts
interface MemorySnapshot {
  timestamp: number;
  heapUsed: number;
  heapTotal: number;
  external: number;
  rss: number;
}

class MemoryTracker {
  private snapshots: MemorySnapshot[] = [];
  private intervalId?: NodeJS.Timeout;

  start(intervalMs = 1000): void {
    this.intervalId = setInterval(() => {
      const usage = process.memoryUsage();
      this.snapshots.push({
        timestamp: Date.now(),
        heapUsed: usage.heapUsed,
        heapTotal: usage.heapTotal,
        external: usage.external,
        rss: usage.rss,
      });
    }, intervalMs);
  }

  stop(): MemorySnapshot[] {
    if (this.intervalId) {
      clearInterval(this.intervalId);
    }
    return this.snapshots;
  }

  detectLeak(): boolean {
    if (this.snapshots.length < 10) return false;

    const recent = this.snapshots.slice(-10);
    const growth = recent.map((s, i) =>
      i > 0 ? s.heapUsed - recent[i - 1].heapUsed : 0
    );

    // 지속적인 증가 패턴 감지
    const positiveGrowth = growth.filter(g => g > 0).length;
    return positiveGrowth > 7; // 80% 이상 증가
  }
}
```

### 3. 객체 추적

```typescript
// object-tracker.ts
const FinalizationRegistry = globalThis.FinalizationRegistry;

const registry = new FinalizationRegistry((heldValue) => {
  console.log(`Object ${heldValue} was garbage collected`);
});

export function trackObject(obj: object, id: string): void {
  registry.register(obj, id);
}
```

## 분석 결과

### 힙 상태

```yaml
heapAnalysis:
  summary:
    heapUsed: 85MB
    heapTotal: 128MB
    external: 12MB
    rss: 156MB
    utilizationRate: 66%

  spaces:
    - name: new_space
      size: 16MB
      used: 8MB
      description: '새로 생성된 객체'

    - name: old_space
      size: 96MB
      used: 72MB
      description: '오래된 객체'

    - name: code_space
      size: 8MB
      used: 4MB
      description: '컴파일된 코드'

    - name: large_object_space
      size: 8MB
      used: 1MB
      description: '대형 객체'
```

### 메모리 누수 탐지

```yaml
leakDetection:
  status: POTENTIAL_LEAK_DETECTED

  evidence:
    - type: 'Continuous growth'
      description: '10분간 힙 메모리 지속 증가'
      growth: '+45MB'

    - type: 'Retained objects'
      description: '해제되지 않는 객체 누적'
      count: 15000

  suspects:
    - location: 'src/cache/InMemoryCache.ts'
      type: 'Unbounded cache'
      evidence: |
        캐시 크기 제한 없음
        만료 정책 없음
      solution: |
        LRU 캐시로 교체
        TTL 설정

    - location: 'src/events/EventEmitter.ts'
      type: 'Event listener leak'
      evidence: |
        리스너 제거 안됨
        동일 리스너 중복 등록
      solution: |
        removeListener 호출
        once() 사용 고려

    - location: 'src/db/ConnectionPool.ts'
      type: 'Connection leak'
      evidence: |
        연결 반환 안됨
        풀 고갈
      solution: |
        finally에서 release() 호출
        타임아웃 설정
```

### 객체 분포

```yaml
objectDistribution:
  byType:
    - type: 'String'
      count: 125000
      size: 25MB
      percentage: 30%

    - type: 'Object'
      count: 85000
      size: 20MB
      percentage: 24%

    - type: 'Array'
      count: 35000
      size: 15MB
      percentage: 18%

    - type: 'Buffer'
      count: 5000
      size: 12MB
      percentage: 14%

    - type: 'Function'
      count: 8000
      size: 8MB
      percentage: 10%

  largest:
    - path: '$.cache.items'
      size: 8MB
      type: 'Map'
      entries: 50000

    - path: '$.buffer.pending'
      size: 5MB
      type: 'Array'
      length: 10000
```

### GC 분석

```yaml
gcAnalysis:
  summary:
    totalGCTime: 450ms
    gcFrequency: '12/minute'
    avgPauseTime: 15ms
    maxPauseTime: 85ms

  byType:
    - type: 'Scavenge (Minor GC)'
      count: 150
      totalTime: 200ms
      avgTime: 1.3ms

    - type: 'Mark-Sweep (Major GC)'
      count: 8
      totalTime: 250ms
      avgTime: 31ms

  recommendations:
    - issue: '긴 Major GC 일시정지'
      cause: '대형 객체 많음'
      solution: 'Incremental marking 활성화'

    - issue: '빈번한 Minor GC'
      cause: '단기 객체 과다 생성'
      solution: '객체 풀링 고려'
```

## 출력 형식

```
🧠 메모리 분석 완료

현재 상태:
- Heap Used: 85MB / 128MB (66%)
- RSS: 156MB
- External: 12MB

⚠️ 잠재적 메모리 누수 감지

누수 의심 영역:
1. [High] InMemoryCache - 무제한 캐시
2. [High] EventEmitter - 리스너 누수
3. [Medium] ConnectionPool - 연결 누수

객체 분포:
- String: 30% (25MB)
- Object: 24% (20MB)
- Array: 18% (15MB)
- Buffer: 14% (12MB)

GC 현황:
- 빈도: 12회/분
- 평균 일시정지: 15ms
- 최대 일시정지: 85ms

권장 조치:
1. [P0] LRU 캐시로 교체
2. [P0] 이벤트 리스너 정리
3. [P1] DB 연결 반환 확인

생성된 파일:
- snapshots/heap-snapshot.heapsnapshot
- reports/memory-analysis.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:npm start",
        "command": "node --expose-gc --max-old-space-size=512"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-profiler` - CPU 프로파일링
- `/code-benchmark` - 벤치마크
- `/optimize` - 성능 최적화
