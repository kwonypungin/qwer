---
name: data-backup
description: "데이터 백업 및 복구 전략. 자동 백업, 복원 테스트, 재해 복구 계획. Use for backup strategy, disaster recovery. Keywords: backup, restore, recovery, disaster, snapshot, replication."
---

# Data Backup & Recovery

데이터 백업 전략을 수립하고 복구 절차를 자동화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: backup-planner
    trigger: 백업 계획 시
    role: 백업 전략 및 스케줄 설계

  - name: recovery-tester
    trigger: 복구 테스트 시
    role: 백업 복원 검증

  - name: dr-designer
    trigger: DR 설계 시
    role: 재해 복구 계획 수립
```

## PostgreSQL 백업

```bash
#!/bin/bash
# scripts/backup-postgres.sh

set -euo pipefail

# Configuration
DB_HOST="${DB_HOST:-localhost}"
DB_NAME="${DB_NAME:-myapp}"
DB_USER="${DB_USER:-postgres}"
BACKUP_DIR="/backups/postgres"
S3_BUCKET="s3://backups-bucket/postgres"
RETENTION_DAYS=30

# Timestamp
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_${TIMESTAMP}.sql.gz"

# Create backup directory
mkdir -p "${BACKUP_DIR}"

echo "Starting backup of ${DB_NAME}..."

# Full backup with compression
pg_dump \
  -h "${DB_HOST}" \
  -U "${DB_USER}" \
  -d "${DB_NAME}" \
  --format=custom \
  --compress=9 \
  --verbose \
  --file="${BACKUP_FILE}"

echo "Backup created: ${BACKUP_FILE}"

# Upload to S3
aws s3 cp "${BACKUP_FILE}" "${S3_BUCKET}/${DB_NAME}_${TIMESTAMP}.dump"
echo "Uploaded to S3"

# Verify backup
pg_restore --list "${BACKUP_FILE}" > /dev/null
echo "Backup verified"

# Cleanup old local backups
find "${BACKUP_DIR}" -name "*.dump" -mtime +${RETENTION_DAYS} -delete
echo "Old local backups cleaned"

# Cleanup old S3 backups
aws s3 ls "${S3_BUCKET}/" | while read -r line; do
  createDate=$(echo "$line" | awk '{print $1" "$2}')
  createDate=$(date -d "$createDate" +%s)
  olderThan=$(date -d "${RETENTION_DAYS} days ago" +%s)
  if [[ $createDate -lt $olderThan ]]; then
    fileName=$(echo "$line" | awk '{print $4}')
    aws s3 rm "${S3_BUCKET}/${fileName}"
  fi
done
echo "Old S3 backups cleaned"

echo "Backup completed successfully!"
```

## 복원 스크립트

```bash
#!/bin/bash
# scripts/restore-postgres.sh

set -euo pipefail

BACKUP_FILE=$1
TARGET_DB="${2:-myapp_restored}"

if [ -z "$BACKUP_FILE" ]; then
  echo "Usage: $0 <backup_file> [target_db]"
  exit 1
fi

# Download from S3 if URL provided
if [[ "$BACKUP_FILE" == s3://* ]]; then
  LOCAL_FILE="/tmp/$(basename $BACKUP_FILE)"
  aws s3 cp "$BACKUP_FILE" "$LOCAL_FILE"
  BACKUP_FILE="$LOCAL_FILE"
fi

echo "Restoring to database: ${TARGET_DB}"

# Create target database
psql -h "${DB_HOST}" -U "${DB_USER}" -c "DROP DATABASE IF EXISTS ${TARGET_DB};"
psql -h "${DB_HOST}" -U "${DB_USER}" -c "CREATE DATABASE ${TARGET_DB};"

# Restore
pg_restore \
  -h "${DB_HOST}" \
  -U "${DB_USER}" \
  -d "${TARGET_DB}" \
  --verbose \
  --no-owner \
  --no-privileges \
  "${BACKUP_FILE}"

echo "Restore completed!"

# Verify
TABLES=$(psql -h "${DB_HOST}" -U "${DB_USER}" -d "${TARGET_DB}" -t -c \
  "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';")
echo "Restored ${TABLES} tables"
```

## Kubernetes CronJob

```yaml
# k8s/backup-cronjob.yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: postgres-backup
spec:
  schedule: "0 2 * * *"  # 매일 02:00
  concurrencyPolicy: Forbid
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 3
  jobTemplate:
    spec:
      template:
        spec:
          containers:
            - name: backup
              image: postgres:15-alpine
              command: ["/scripts/backup-postgres.sh"]
              env:
                - name: DB_HOST
                  valueFrom:
                    secretKeyRef:
                      name: postgres-credentials
                      key: host
                - name: DB_USER
                  valueFrom:
                    secretKeyRef:
                      name: postgres-credentials
                      key: username
                - name: PGPASSWORD
                  valueFrom:
                    secretKeyRef:
                      name: postgres-credentials
                      key: password
              volumeMounts:
                - name: scripts
                  mountPath: /scripts
                - name: backups
                  mountPath: /backups
          volumes:
            - name: scripts
              configMap:
                name: backup-scripts
                defaultMode: 0755
            - name: backups
              persistentVolumeClaim:
                claimName: backup-pvc
          restartPolicy: OnFailure
```

## 재해 복구 계획

```yaml
# DR Plan
disasterRecoveryPlan:
  objectives:
    rpo: "1 hour"  # Recovery Point Objective
    rto: "4 hours" # Recovery Time Objective

  backupStrategy:
    full:
      frequency: "daily"
      retention: "30 days"
      location: "s3://backups-primary"

    incremental:
      frequency: "hourly"
      retention: "7 days"
      method: "WAL archiving"

    replication:
      type: "streaming"
      replicas: 2
      locations: ["us-east-1", "eu-west-1"]

  recoveryProcedure:
    steps:
      - name: "Assess damage"
        actions:
          - "Identify affected systems"
          - "Determine data loss extent"

      - name: "Activate DR site"
        actions:
          - "Promote replica to primary"
          - "Update DNS records"
          - "Verify connectivity"

      - name: "Restore data"
        actions:
          - "Apply latest full backup"
          - "Apply incremental backups"
          - "Verify data integrity"

      - name: "Validate"
        actions:
          - "Run data quality checks"
          - "Test application functionality"
          - "Monitor for issues"

  testing:
    frequency: "quarterly"
    scope: "full failover simulation"
    documentation: "required"
```

## 출력 형식

```
💾 백업 전략 생성 완료

백업 정책:
- Full Backup: 매일 02:00 UTC
- Incremental: 매시간 (WAL)
- 보존 기간: 30일

저장 위치:
- Primary: s3://backups-primary/
- Secondary: s3://backups-secondary/ (Cross-region)

복제:
- 스트리밍 복제 (2개 레플리카)
- 지연: < 1초

DR 목표:
- RPO: 1시간
- RTO: 4시간

생성된 파일:
- scripts/backup-postgres.sh
- scripts/restore-postgres.sh
- k8s/backup-cronjob.yaml
- docs/dr-plan.md

다음 단계:
1. AWS S3 버킷 생성
2. IAM 역할 설정
3. CronJob 배포
4. 복원 테스트 실행
```

## 관련 명령어

- `/data-migration` - 마이그레이션
- `/devops-monitoring` - 모니터링
- `/doc-runbook` - 런북 작성
