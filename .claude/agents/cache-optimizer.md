---
name: cache-optimizer
description: 캐싱 전략 최적화. Redis, 메모리 캐시, TTL 관리.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "성능 최적화 시"
  - condition: "캐싱 구현 시"
  - condition: "DB 부하 감소 필요 시"
runInBackground: true
---

# Cache Optimizer

캐싱 전략을 최적화합니다.

## 자동 실행 조건
- 성능 최적화
- 반복 쿼리 최적화
- DB 부하 감소

## 캐시 레이어
- L1: 메모리 (node-cache)
- L2: Redis
- L3: CDN

## 전략
| Strategy | Description |
|----------|-------------|
| Cache-aside | 앱에서 캐시 관리 |
| Write-through | 쓰기 시 캐시 갱신 |
| Write-behind | 비동기 쓰기 |

## 무효화 패턴
```typescript
// TTL
await redis.setex('key', 3600, value);

// Tag-based
await invalidateByTag('user:123');

// Event-based
pubsub.on('user:updated', invalidateCache);
```

## 출력
```
src/cache/
├── redis.ts
├── strategies/
└── invalidation/
```
