---
name: data-pipeline
description: "데이터 파이프라인 구축. ETL/ELT 프로세스, 스트리밍 처리, 배치 작업, 데이터 웨어하우스 적재. Use for data pipeline, ETL. Keywords: pipeline, etl, elt, streaming, batch, data-warehouse."
---

# Data Pipeline

데이터 파이프라인을 설계하고 구축합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: pipeline-designer
    trigger: 파이프라인 설계 시
    role: DAG 구조 및 데이터 흐름 설계

  - name: transform-builder
    trigger: 변환 로직 생성 시
    role: 데이터 변환 로직 구현

  - name: scheduler-config
    trigger: 스케줄러 설정 시
    role: 배치 스케줄링 설정
```

## Apache Airflow DAG

```python
# dags/user_analytics_pipeline.py
from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.operators.postgres import PostgresOperator
from airflow.providers.amazon.aws.transfers.sql_to_s3 import SqlToS3Operator

default_args = {
    'owner': 'data-team',
    'depends_on_past': False,
    'email': ['data-alerts@company.com'],
    'email_on_failure': True,
    'email_on_retry': False,
    'retries': 3,
    'retry_delay': timedelta(minutes=5),
}

with DAG(
    'user_analytics_pipeline',
    default_args=default_args,
    description='Daily user analytics ETL pipeline',
    schedule_interval='0 2 * * *',  # 매일 02:00
    start_date=datetime(2025, 1, 1),
    catchup=False,
    tags=['analytics', 'users'],
) as dag:

    # Task 1: Extract from source
    extract_users = SqlToS3Operator(
        task_id='extract_users',
        query="""
            SELECT
                id,
                email,
                created_at,
                last_login_at,
                order_count,
                total_spent
            FROM users
            WHERE updated_at >= '{{ ds }}'
        """,
        s3_bucket='data-lake',
        s3_key='raw/users/{{ ds }}/users.parquet',
        file_format='parquet',
        postgres_conn_id='source_db',
    )

    # Task 2: Transform
    def transform_users(**context):
        import pandas as pd
        from awswrangler import s3

        ds = context['ds']

        # Read from S3
        df = s3.read_parquet(f's3://data-lake/raw/users/{ds}/')

        # Transformations
        df['is_active'] = df['last_login_at'] > pd.Timestamp.now() - pd.Timedelta(days=30)
        df['customer_segment'] = pd.cut(
            df['total_spent'],
            bins=[0, 100, 500, 1000, float('inf')],
            labels=['bronze', 'silver', 'gold', 'platinum']
        )
        df['ltv_score'] = df['total_spent'] / (
            (pd.Timestamp.now() - df['created_at']).dt.days + 1
        ) * 365

        # Write to processed layer
        s3.to_parquet(
            df,
            path=f's3://data-lake/processed/users/{ds}/',
            partition_cols=['customer_segment'],
        )

    transform = PythonOperator(
        task_id='transform_users',
        python_callable=transform_users,
    )

    # Task 3: Load to DWH
    load_to_dwh = PostgresOperator(
        task_id='load_to_dwh',
        postgres_conn_id='dwh',
        sql="""
            COPY dwh.dim_users
            FROM 's3://data-lake/processed/users/{{ ds }}/'
            IAM_ROLE 'arn:aws:iam::123456789:role/redshift-s3'
            FORMAT PARQUET;
        """,
    )

    # Task 4: Data quality check
    def check_data_quality(**context):
        from great_expectations import DataContext

        context = DataContext()
        results = context.run_checkpoint('users_checkpoint')

        if not results.success:
            raise ValueError('Data quality check failed')

    quality_check = PythonOperator(
        task_id='data_quality_check',
        python_callable=check_data_quality,
    )

    # Task 5: Notify
    def send_notification(**context):
        # Slack notification logic
        pass

    notify = PythonOperator(
        task_id='notify_completion',
        python_callable=send_notification,
        trigger_rule='all_done',
    )

    # DAG dependencies
    extract_users >> transform >> load_to_dwh >> quality_check >> notify
```

## 스트리밍 파이프라인 (Kafka)

```typescript
// streaming/user-events-processor.ts
import { Kafka, Consumer, EachMessagePayload } from 'kafkajs';
import { PrismaClient } from '@prisma/client';

const kafka = new Kafka({
  clientId: 'user-events-processor',
  brokers: ['kafka:9092'],
});

const consumer: Consumer = kafka.consumer({ groupId: 'analytics-group' });
const prisma = new PrismaClient();

interface UserEvent {
  userId: string;
  eventType: 'page_view' | 'click' | 'purchase';
  timestamp: string;
  metadata: Record<string, unknown>;
}

async function processMessage({ message }: EachMessagePayload) {
  const event: UserEvent = JSON.parse(message.value!.toString());

  // Event processing logic
  switch (event.eventType) {
    case 'page_view':
      await prisma.pageView.create({
        data: {
          userId: event.userId,
          timestamp: new Date(event.timestamp),
          page: event.metadata.page as string,
        },
      });
      break;

    case 'purchase':
      await prisma.purchase.create({
        data: {
          userId: event.userId,
          timestamp: new Date(event.timestamp),
          amount: event.metadata.amount as number,
          productId: event.metadata.productId as string,
        },
      });

      // Update user aggregates
      await prisma.user.update({
        where: { id: event.userId },
        data: {
          totalSpent: { increment: event.metadata.amount as number },
          orderCount: { increment: 1 },
        },
      });
      break;
  }
}

async function run() {
  await consumer.connect();
  await consumer.subscribe({ topic: 'user-events', fromBeginning: false });

  await consumer.run({
    eachMessage: processMessage,
  });
}

run().catch(console.error);
```

## dbt 모델

```sql
-- models/marts/dim_users.sql
{{ config(
    materialized='table',
    schema='marts',
    tags=['daily']
) }}

WITH users AS (
    SELECT * FROM {{ ref('stg_users') }}
),

orders AS (
    SELECT * FROM {{ ref('stg_orders') }}
),

user_orders AS (
    SELECT
        user_id,
        COUNT(*) AS order_count,
        SUM(total_amount) AS total_spent,
        MIN(created_at) AS first_order_at,
        MAX(created_at) AS last_order_at
    FROM orders
    GROUP BY user_id
)

SELECT
    u.id AS user_id,
    u.email,
    u.name,
    u.created_at,
    COALESCE(o.order_count, 0) AS order_count,
    COALESCE(o.total_spent, 0) AS total_spent,
    o.first_order_at,
    o.last_order_at,
    CASE
        WHEN o.total_spent >= 1000 THEN 'platinum'
        WHEN o.total_spent >= 500 THEN 'gold'
        WHEN o.total_spent >= 100 THEN 'silver'
        ELSE 'bronze'
    END AS customer_segment,
    DATEDIFF('day', u.created_at, CURRENT_DATE) AS days_since_signup,
    COALESCE(o.total_spent, 0) /
        NULLIF(DATEDIFF('day', u.created_at, CURRENT_DATE), 0) * 365 AS annual_ltv
FROM users u
LEFT JOIN user_orders o ON u.id = o.user_id
```

## 출력 형식

```
📊 데이터 파이프라인 생성 완료

파이프라인: user_analytics_pipeline
유형: 배치 ETL (Daily)
스케줄: 매일 02:00 UTC

DAG 구조:
extract_users → transform → load_to_dwh → quality_check → notify

데이터 흐름:
Source (PostgreSQL)
    ↓
Raw Layer (S3/Parquet)
    ↓
Processed Layer (S3/Parquet, Partitioned)
    ↓
DWH (Redshift)

생성된 파일:
- dags/user_analytics_pipeline.py
- models/marts/dim_users.sql
- streaming/user-events-processor.ts

의존성:
- Airflow 2.x
- dbt 1.x
- KafkaJS
```

## 관련 명령어

- `/data-schema` - 스키마 설계
- `/data-validation` - 데이터 검증
- `/devops-monitoring` - 모니터링 설정
