---
name: api-designer
description: "REST/GraphQL API 설계 도구. OpenAPI 3.1/GraphQL SDL 스키마 생성, 엔드포인트 설계, 리소스 모델링. Use for API design, schema generation, endpoint planning. Keywords: api, rest, graphql, openapi, swagger, schema, endpoint, resource."
---

# API Designer

REST API 및 GraphQL API를 설계하고 OpenAPI/GraphQL 스키마를 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: api-schema-generator
    trigger: 스키마 생성 요청 시
    role: OpenAPI 3.1 또는 GraphQL SDL 스키마 자동 생성

  - name: api-validator
    trigger: 스키마 검증 시
    role: API 설계 규칙 준수 검증
```

## 실행 컨텍스트

### 자동 로드 파일
- `conductor/tech-stack.md` - API 프레임워크 확인
- `conductor/code_styleguides/api.md` - API 스타일 가이드

## 워크플로우

### 1. 요구사항 분석

```
입력: 기능 설명 또는 spec.md
출력: 리소스 목록, 관계도
```

### 2. 리소스 모델링

```yaml
Resource:
  name: string
  attributes:
    - name: string
      type: string|number|boolean|object|array
      required: boolean
      description: string
  relationships:
    - type: hasOne|hasMany|belongsTo
      target: ResourceName
```

### 3. 엔드포인트 설계

```
RESTful 규칙:
- GET /resources - 목록 조회
- GET /resources/:id - 단일 조회
- POST /resources - 생성
- PUT /resources/:id - 전체 수정
- PATCH /resources/:id - 부분 수정
- DELETE /resources/:id - 삭제
```

### 4. OpenAPI 3.1 스키마 생성

```yaml
openapi: 3.1.0
info:
  title: API Title
  version: 1.0.0
paths:
  /resources:
    get:
      summary: List resources
      responses:
        '200':
          description: Success
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ResourceList'
components:
  schemas:
    Resource:
      type: object
      properties:
        id:
          type: string
          format: uuid
```

### 5. GraphQL SDL 생성 (옵션)

```graphql
type Resource {
  id: ID!
  name: String!
  createdAt: DateTime!
}

type Query {
  resources: [Resource!]!
  resource(id: ID!): Resource
}

type Mutation {
  createResource(input: CreateResourceInput!): Resource!
}
```

## 출력 형식

```
📐 API 설계 완료

리소스:
- Resource1 (CRUD)
- Resource2 (Read-only)

엔드포인트:
- GET /api/v1/resources
- POST /api/v1/resources
- ...

생성된 파일:
- openapi.yaml (또는 schema.graphql)
- docs/api-reference.md

검증 결과:
✅ RESTful 규칙 준수
✅ 네이밍 컨벤션 준수
✅ 버전닝 적용됨
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/openapi.yaml",
        "command": "npx @redocly/cli lint openapi.yaml"
      }
    ]
  }
}
```

## 관련 명령어

- `/api-client-gen` - API 클라이언트 코드 생성
- `/api-mock-server` - 목 서버 생성
- `/doc-api` - API 문서 생성
