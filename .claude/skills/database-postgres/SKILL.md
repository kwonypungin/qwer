---
name: database-postgres
description: "PostgreSQL 데이터베이스 관리. 쿼리 최적화, 인덱스 설계, 파티셔닝, 레플리케이션, 백업/복구. Use for PostgreSQL administration. Keywords: postgres, postgresql, sql, database, index, query, partition."
---

# PostgreSQL Database Management

PostgreSQL 데이터베이스를 설계하고 최적화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: query-optimizer
    trigger: 쿼리 최적화 시
    role: 실행 계획 분석 및 최적화

  - name: schema-designer
    trigger: 스키마 설계 시
    role: 테이블/인덱스 설계

  - name: dba-advisor
    trigger: 운영 관리 시
    role: 성능 튜닝 및 유지보수
```

## 쿼리 최적화

```sql
-- 실행 계획 분석
EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
    u.id,
    u.name,
    COUNT(o.id) as order_count,
    SUM(o.total_amount) as total_spent
FROM users u
LEFT JOIN orders o ON u.id = o.user_id
WHERE u.created_at >= NOW() - INTERVAL '30 days'
GROUP BY u.id, u.name
HAVING COUNT(o.id) > 0
ORDER BY total_spent DESC
LIMIT 100;

-- 인덱스 추천
CREATE INDEX CONCURRENTLY idx_users_created_at
ON users (created_at)
WHERE created_at >= NOW() - INTERVAL '90 days';

CREATE INDEX CONCURRENTLY idx_orders_user_id_total
ON orders (user_id, total_amount);

-- 복합 인덱스 (커버링)
CREATE INDEX CONCURRENTLY idx_orders_covering
ON orders (user_id)
INCLUDE (total_amount, created_at);
```

## 파티셔닝 전략

```sql
-- 범위 파티셔닝 (시계열 데이터)
CREATE TABLE events (
    id BIGSERIAL,
    event_type VARCHAR(50) NOT NULL,
    payload JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (id, created_at)
) PARTITION BY RANGE (created_at);

-- 월별 파티션 생성
CREATE TABLE events_2024_01 PARTITION OF events
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
CREATE TABLE events_2024_02 PARTITION OF events
    FOR VALUES FROM ('2024-02-01') TO ('2024-03-01');

-- 자동 파티션 생성 함수
CREATE OR REPLACE FUNCTION create_monthly_partition()
RETURNS void AS $$
DECLARE
    partition_date DATE;
    partition_name TEXT;
    start_date DATE;
    end_date DATE;
BEGIN
    partition_date := DATE_TRUNC('month', NOW() + INTERVAL '1 month');
    partition_name := 'events_' || TO_CHAR(partition_date, 'YYYY_MM');
    start_date := partition_date;
    end_date := partition_date + INTERVAL '1 month';

    EXECUTE FORMAT(
        'CREATE TABLE IF NOT EXISTS %I PARTITION OF events
         FOR VALUES FROM (%L) TO (%L)',
        partition_name, start_date, end_date
    );
END;
$$ LANGUAGE plpgsql;

-- 리스트 파티셔닝 (멀티테넌트)
CREATE TABLE tenant_data (
    id BIGSERIAL,
    tenant_id INTEGER NOT NULL,
    data JSONB,
    PRIMARY KEY (id, tenant_id)
) PARTITION BY LIST (tenant_id);

CREATE TABLE tenant_data_1 PARTITION OF tenant_data FOR VALUES IN (1);
CREATE TABLE tenant_data_2 PARTITION OF tenant_data FOR VALUES IN (2);
```

## 연결 풀링 설정

```typescript
// src/database/pool.ts
import { Pool, PoolConfig, QueryResult } from 'pg';

const poolConfig: PoolConfig = {
  host: process.env.DB_HOST,
  port: parseInt(process.env.DB_PORT || '5432'),
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,

  // 풀 설정
  min: 5,
  max: 20,
  idleTimeoutMillis: 30000,
  connectionTimeoutMillis: 5000,

  // SSL
  ssl: process.env.NODE_ENV === 'production' ? {
    rejectUnauthorized: true,
    ca: process.env.DB_CA_CERT,
  } : false,

  // 쿼리 타임아웃
  statement_timeout: 30000,
  query_timeout: 30000,
};

export const pool = new Pool(poolConfig);

// 연결 상태 모니터링
pool.on('connect', () => {
  console.log('New client connected to pool');
});

pool.on('error', (err) => {
  console.error('Unexpected pool error', err);
});

// 헬스 체크
export async function checkDatabaseHealth(): Promise<boolean> {
  try {
    const result = await pool.query('SELECT 1');
    return result.rows.length === 1;
  } catch {
    return false;
  }
}

// 트랜잭션 헬퍼
export async function withTransaction<T>(
  callback: (client: any) => Promise<T>
): Promise<T> {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const result = await callback(client);
    await client.query('COMMIT');
    return result;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

// 배치 삽입
export async function batchInsert<T extends Record<string, any>>(
  table: string,
  records: T[],
  batchSize: number = 1000
): Promise<number> {
  if (records.length === 0) return 0;

  const columns = Object.keys(records[0]);
  let insertedCount = 0;

  for (let i = 0; i < records.length; i += batchSize) {
    const batch = records.slice(i, i + batchSize);
    const values: any[] = [];
    const placeholders: string[] = [];

    batch.forEach((record, idx) => {
      const rowPlaceholders = columns.map((_, colIdx) =>
        `$${idx * columns.length + colIdx + 1}`
      );
      placeholders.push(`(${rowPlaceholders.join(', ')})`);
      values.push(...columns.map(col => record[col]));
    });

    const query = `
      INSERT INTO ${table} (${columns.join(', ')})
      VALUES ${placeholders.join(', ')}
      ON CONFLICT DO NOTHING
    `;

    const result = await pool.query(query, values);
    insertedCount += result.rowCount || 0;
  }

  return insertedCount;
}
```

## 성능 모니터링 쿼리

```sql
-- 느린 쿼리 분석
SELECT
    query,
    calls,
    total_time / 1000 as total_seconds,
    mean_time / 1000 as mean_seconds,
    rows,
    100.0 * shared_blks_hit / NULLIF(shared_blks_hit + shared_blks_read, 0) AS hit_percent
FROM pg_stat_statements
ORDER BY total_time DESC
LIMIT 20;

-- 테이블 크기
SELECT
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname || '.' || tablename)) AS total_size,
    pg_size_pretty(pg_relation_size(schemaname || '.' || tablename)) AS table_size,
    pg_size_pretty(pg_indexes_size(schemaname || '.' || tablename)) AS index_size
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname || '.' || tablename) DESC;

-- 인덱스 사용률
SELECT
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM pg_stat_user_indexes
ORDER BY idx_scan ASC;

-- 미사용 인덱스
SELECT
    schemaname || '.' || tablename AS table,
    indexname,
    pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes
WHERE idx_scan = 0
AND indexrelname NOT LIKE '%_pkey'
ORDER BY pg_relation_size(indexrelid) DESC;

-- 캐시 히트율
SELECT
    sum(heap_blks_read) as heap_read,
    sum(heap_blks_hit) as heap_hit,
    sum(heap_blks_hit) / NULLIF(sum(heap_blks_hit) + sum(heap_blks_read), 0) * 100 as cache_hit_ratio
FROM pg_statio_user_tables;

-- 데드 튜플 (VACUUM 필요)
SELECT
    schemaname,
    relname,
    n_live_tup,
    n_dead_tup,
    ROUND(100.0 * n_dead_tup / NULLIF(n_live_tup + n_dead_tup, 0), 2) AS dead_percent,
    last_vacuum,
    last_autovacuum
FROM pg_stat_user_tables
WHERE n_dead_tup > 1000
ORDER BY n_dead_tup DESC;
```

## 백업 및 복구

```bash
#!/bin/bash
# scripts/backup.sh

DB_HOST="${DB_HOST:-localhost}"
DB_NAME="${DB_NAME:-mydb}"
DB_USER="${DB_USER:-postgres}"
BACKUP_DIR="${BACKUP_DIR:-/backups}"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_${DATE}.sql.gz"

# 논리적 백업 (pg_dump)
pg_dump -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" \
    --format=custom \
    --compress=9 \
    --verbose \
    --file="${BACKUP_FILE%.gz}.dump"

# 또는 SQL 형식
pg_dump -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" | gzip > "$BACKUP_FILE"

# S3 업로드
aws s3 cp "$BACKUP_FILE" "s3://backups/${DB_NAME}/"

# 30일 이상 된 백업 삭제
find "$BACKUP_DIR" -name "*.sql.gz" -mtime +30 -delete

# 복구
# pg_restore -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" backup.dump
```

## 출력 형식

```
🐘 PostgreSQL 분석 완료

데이터베이스: production
버전: PostgreSQL 15.4

테이블 분석:
├── users: 1.2GB (인덱스: 450MB)
├── orders: 8.5GB (인덱스: 2.1GB)
├── events: 25GB (파티션: 12개)
└── products: 890MB

성능 지표:
├── 캐시 히트율: 98.5% ✅
├── 인덱스 사용률: 92% ✅
├── 데드 튜플 비율: 2.1% ✅
└── 연결 사용률: 45/100

최적화 권장:
⚠️ idx_orders_status 미사용 (삭제 권장)
⚠️ events 테이블 VACUUM 필요
✅ 쿼리 성능 양호

쿼리 분석:
├── 느린 쿼리: 3개 발견
├── 누락 인덱스: 2개 권장
└── 평균 응답 시간: 12ms
```

## 관련 명령어

- `/data-migration` - 마이그레이션
- `/data-schema` - 스키마 설계
- `/devops-monitoring` - 모니터링
