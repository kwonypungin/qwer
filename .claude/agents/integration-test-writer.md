---
name: integration-test-writer
description: 통합 테스트 작성. 모듈 간 상호작용, DB, API 테스트.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "API 엔드포인트 추가 시"
  - condition: "DB 스키마 변경 시"
  - condition: "서비스 연동 구현 시"
runInBackground: true
---

# Integration Test Writer

모듈 간 통합 테스트를 작성합니다.

## 자동 실행 조건
- API 구현 완료 시
- DB 연동 코드 작성 시
- 서비스 간 호출 구현 시

## 테스트 범위
- API Integration
- Database Integration
- Service Integration
- Message Queue

## 환경 설정
```yaml
services:
  test-db: postgres:15
  test-redis: redis:7
```

## Fixture 관리
```
tests/fixtures/
tests/helpers/
tests/integration/
```
