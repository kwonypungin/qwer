---
name: api-doc-writer
description: API 문서 작성. OpenAPI/Swagger, GraphQL 스키마 문서화.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "API 엔드포인트 추가 시"
  - condition: "API 변경 시"
  - condition: "문서 요청 시"
runInBackground: true
---

# API Doc Writer

API 문서를 자동 생성합니다.

## 자동 실행 조건
- 새 API 엔드포인트
- API 스키마 변경
- 문서 생성 요청

## 지원 형식
- OpenAPI 3.1
- Swagger 2.0
- GraphQL SDL
- AsyncAPI

## 문서 구조
```yaml
openapi: 3.1.0
info:
  title: My API
  version: 1.0.0
paths:
  /users:
    get:
      summary: Get users
      responses:
        '200':
          description: Success
```

## 출력
```
docs/api/
├── openapi.yaml
├── redoc.html
└── swagger-ui/
```
