---
name: test-data-generator
description: 테스트 데이터 생성. 시드 데이터, 픽스처, 팩토리 패턴.
tools: Read, Write, Edit, Bash, Grep
model: opus
autoTrigger:
  - condition: "테스트 작성 시"
  - condition: "DB 스키마 변경 시"
  - condition: "시드 데이터 필요 시"
runInBackground: true
---

# Test Data Generator

테스트 데이터를 생성합니다.

## 자동 실행 조건
- 새 테스트 작성 시
- DB 스키마 변경 시
- 통합 테스트 준비 시

## 생성 전략
- Factory Pattern
- Builder Pattern
- Faker 라이브러리

## 데이터 유형
- Fixtures (정적)
- Factories (동적)
- Seeds (초기화)

## 도구
| Lang | Library |
|------|---------|
| TS/JS | faker.js |
| Go | gofakeit |
| Python | Faker |

## 출력 경로
```
tests/fixtures/
tests/factories/
seeds/
```
