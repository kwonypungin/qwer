---
name: data-cache
description: "캐싱 전략 구현. Redis, 메모리 캐시, 캐시 무효화, TTL 관리. Use for caching strategy. Keywords: cache, redis, memory, ttl, invalidation."
---

# Caching Strategy

효과적인 캐싱 전략을 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: cache-designer
    trigger: 캐시 설계 시
    role: 캐싱 전략 및 구조 설계

  - name: invalidation-planner
    trigger: 무효화 설계 시
    role: 캐시 무효화 패턴 정의

  - name: performance-optimizer
    trigger: 성능 최적화 시
    role: 캐시 히트율 분석 및 최적화
```

## Redis 캐시 매니저

```typescript
// src/cache/redis-cache.ts
import Redis from 'ioredis';

interface CacheOptions {
  ttl?: number;          // 초 단위
  prefix?: string;
  serialize?: boolean;
}

interface CacheStats {
  hits: number;
  misses: number;
  hitRate: number;
}

export class RedisCache {
  private client: Redis;
  private prefix: string;
  private stats = { hits: 0, misses: 0 };

  constructor(url: string, options: { prefix?: string } = {}) {
    this.client = new Redis(url);
    this.prefix = options.prefix || 'cache:';
  }

  private key(key: string): string {
    return `${this.prefix}${key}`;
  }

  async get<T>(key: string): Promise<T | null> {
    const data = await this.client.get(this.key(key));

    if (data === null) {
      this.stats.misses++;
      return null;
    }

    this.stats.hits++;
    return JSON.parse(data) as T;
  }

  async set<T>(key: string, value: T, options: CacheOptions = {}): Promise<void> {
    const { ttl = 3600 } = options;
    const data = JSON.stringify(value);

    if (ttl > 0) {
      await this.client.setex(this.key(key), ttl, data);
    } else {
      await this.client.set(this.key(key), data);
    }
  }

  async getOrSet<T>(
    key: string,
    factory: () => Promise<T>,
    options: CacheOptions = {}
  ): Promise<T> {
    const cached = await this.get<T>(key);

    if (cached !== null) {
      return cached;
    }

    const value = await factory();
    await this.set(key, value, options);
    return value;
  }

  async delete(key: string): Promise<void> {
    await this.client.del(this.key(key));
  }

  async deletePattern(pattern: string): Promise<number> {
    const keys = await this.client.keys(this.key(pattern));
    if (keys.length === 0) return 0;
    return await this.client.del(...keys);
  }

  async invalidateTag(tag: string): Promise<number> {
    // 태그 기반 무효화
    const tagKey = `tag:${tag}`;
    const members = await this.client.smembers(tagKey);

    if (members.length === 0) return 0;

    const pipeline = this.client.pipeline();
    members.forEach((key) => pipeline.del(key));
    pipeline.del(tagKey);
    await pipeline.exec();

    return members.length;
  }

  async setWithTags<T>(
    key: string,
    value: T,
    tags: string[],
    options: CacheOptions = {}
  ): Promise<void> {
    const fullKey = this.key(key);

    // 값 저장
    await this.set(key, value, options);

    // 태그에 키 추가
    const pipeline = this.client.pipeline();
    tags.forEach((tag) => {
      pipeline.sadd(`tag:${tag}`, fullKey);
    });
    await pipeline.exec();
  }

  getStats(): CacheStats {
    const total = this.stats.hits + this.stats.misses;
    return {
      ...this.stats,
      hitRate: total > 0 ? this.stats.hits / total : 0,
    };
  }

  async close(): Promise<void> {
    await this.client.quit();
  }
}
```

## 메모리 캐시 (LRU)

```typescript
// src/cache/memory-cache.ts
interface CacheEntry<T> {
  value: T;
  expiry: number | null;
  lastAccess: number;
}

export class MemoryCache {
  private cache = new Map<string, CacheEntry<any>>();
  private maxSize: number;

  constructor(maxSize = 1000) {
    this.maxSize = maxSize;
    // 주기적 만료 체크
    setInterval(() => this.cleanup(), 60000);
  }

  get<T>(key: string): T | null {
    const entry = this.cache.get(key);

    if (!entry) return null;

    // 만료 체크
    if (entry.expiry && Date.now() > entry.expiry) {
      this.cache.delete(key);
      return null;
    }

    // LRU 업데이트
    entry.lastAccess = Date.now();
    return entry.value as T;
  }

  set<T>(key: string, value: T, ttlMs?: number): void {
    // 용량 초과 시 LRU 제거
    if (this.cache.size >= this.maxSize) {
      this.evictLRU();
    }

    this.cache.set(key, {
      value,
      expiry: ttlMs ? Date.now() + ttlMs : null,
      lastAccess: Date.now(),
    });
  }

  delete(key: string): boolean {
    return this.cache.delete(key);
  }

  clear(): void {
    this.cache.clear();
  }

  private evictLRU(): void {
    let oldest: string | null = null;
    let oldestTime = Infinity;

    for (const [key, entry] of this.cache) {
      if (entry.lastAccess < oldestTime) {
        oldest = key;
        oldestTime = entry.lastAccess;
      }
    }

    if (oldest) {
      this.cache.delete(oldest);
    }
  }

  private cleanup(): void {
    const now = Date.now();
    for (const [key, entry] of this.cache) {
      if (entry.expiry && now > entry.expiry) {
        this.cache.delete(key);
      }
    }
  }

  get size(): number {
    return this.cache.size;
  }
}
```

## 캐시 데코레이터

```typescript
// src/cache/decorators.ts
import { RedisCache } from './redis-cache';

const cache = new RedisCache(process.env.REDIS_URL!);

interface CacheDecoratorOptions {
  ttl?: number;
  keyGenerator?: (...args: any[]) => string;
  tags?: string[];
}

export function Cached(options: CacheDecoratorOptions = {}) {
  return function (
    target: any,
    propertyKey: string,
    descriptor: PropertyDescriptor
  ) {
    const originalMethod = descriptor.value;
    const { ttl = 3600, keyGenerator, tags = [] } = options;

    descriptor.value = async function (...args: any[]) {
      const key = keyGenerator
        ? keyGenerator(...args)
        : `${target.constructor.name}:${propertyKey}:${JSON.stringify(args)}`;

      // 캐시 확인
      const cached = await cache.get(key);
      if (cached !== null) {
        return cached;
      }

      // 원본 메서드 실행
      const result = await originalMethod.apply(this, args);

      // 캐시 저장
      if (tags.length > 0) {
        await cache.setWithTags(key, result, tags, { ttl });
      } else {
        await cache.set(key, result, { ttl });
      }

      return result;
    };

    return descriptor;
  };
}

export function CacheInvalidate(tags: string[]) {
  return function (
    target: any,
    propertyKey: string,
    descriptor: PropertyDescriptor
  ) {
    const originalMethod = descriptor.value;

    descriptor.value = async function (...args: any[]) {
      const result = await originalMethod.apply(this, args);

      // 태그 무효화
      for (const tag of tags) {
        await cache.invalidateTag(tag);
      }

      return result;
    };

    return descriptor;
  };
}

// 사용 예시
class UserService {
  @Cached({ ttl: 3600, tags: ['users'] })
  async getUser(id: string) {
    // DB 조회
  }

  @Cached({
    keyGenerator: (email) => `user:email:${email}`,
    tags: ['users'],
  })
  async getUserByEmail(email: string) {
    // DB 조회
  }

  @CacheInvalidate(['users'])
  async updateUser(id: string, data: any) {
    // DB 업데이트
  }
}
```

## 캐시 패턴

```typescript
// src/cache/patterns.ts

// Cache-Aside (Lazy Loading)
async function cacheAside<T>(
  key: string,
  fetch: () => Promise<T>,
  ttl: number
): Promise<T> {
  const cached = await cache.get<T>(key);
  if (cached) return cached;

  const data = await fetch();
  await cache.set(key, data, { ttl });
  return data;
}

// Write-Through
async function writeThrough<T>(
  key: string,
  data: T,
  persist: (data: T) => Promise<void>,
  ttl: number
): Promise<void> {
  await persist(data);
  await cache.set(key, data, { ttl });
}

// Write-Behind (Write-Back)
class WriteBehindBuffer<T> {
  private buffer: Map<string, T> = new Map();
  private flushInterval: NodeJS.Timeout;

  constructor(
    private persist: (entries: Map<string, T>) => Promise<void>,
    flushMs = 5000
  ) {
    this.flushInterval = setInterval(() => this.flush(), flushMs);
  }

  async write(key: string, data: T): Promise<void> {
    this.buffer.set(key, data);
    await cache.set(key, data, { ttl: 3600 });
  }

  private async flush(): Promise<void> {
    if (this.buffer.size === 0) return;

    const entries = new Map(this.buffer);
    this.buffer.clear();

    try {
      await this.persist(entries);
    } catch (error) {
      // 실패 시 버퍼에 복구
      entries.forEach((v, k) => this.buffer.set(k, v));
      throw error;
    }
  }

  async close(): Promise<void> {
    clearInterval(this.flushInterval);
    await this.flush();
  }
}
```

## 출력 형식

```
💾 캐싱 전략 설정 완료

캐시 유형: Redis + Memory (L2)

설정:
├── Redis URL: redis://localhost:6379
├── Key Prefix: app:cache:
├── Default TTL: 3600초
└── Max Memory Cache: 1000 항목

패턴 적용:
✅ Cache-Aside (읽기)
✅ Write-Through (쓰기)
✅ Tag-based Invalidation

데코레이터:
- @Cached({ ttl, tags })
- @CacheInvalidate(tags)

무효화 전략:
- 태그 기반: users, products, orders
- 패턴 삭제: user:* 지원
- TTL 자동 만료

모니터링:
- 히트율: /metrics/cache
- 메모리 사용량: Redis INFO

명령어:
npm run cache:stats    # 캐시 통계
npm run cache:clear    # 전체 캐시 삭제
npm run cache:warm     # 캐시 워밍
```

## 관련 명령어

- `/devops-monitoring` - 모니터링 설정
- `/test-performance` - 성능 테스트
- `/data-pipeline` - 데이터 파이프라인
