---
name: doc-api
description: "API 문서 생성. OpenAPI/Swagger 기반 문서화, 엔드포인트 설명, 예제 코드 생성. Use for API documentation, endpoint docs. Keywords: api-docs, swagger, openapi, redoc, endpoint, documentation."
---

# API Documentation

API 문서를 자동 생성하고 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: schema-extractor
    trigger: 스키마 추출 시
    role: 코드에서 OpenAPI 스키마 추출

  - name: doc-generator
    trigger: 문서 생성 시
    role: Swagger/Redoc 문서 생성

  - name: example-builder
    trigger: 예제 생성 시
    role: API 호출 예제 코드 생성
```

## OpenAPI 스키마

### 기본 구조

```yaml
# openapi.yaml
openapi: 3.1.0
info:
  title: My API
  description: |
    ## 개요
    이 API는 사용자 관리 및 주문 처리를 위한 RESTful API입니다.

    ## 인증
    모든 API 요청에는 Bearer 토큰이 필요합니다.
    ```
    Authorization: Bearer <your-token>
    ```

    ## Rate Limiting
    - 인증된 요청: 1000 req/min
    - 비인증 요청: 100 req/min
  version: 1.0.0
  contact:
    name: API Support
    email: api@example.com
  license:
    name: MIT

servers:
  - url: https://api.example.com/v1
    description: Production
  - url: https://staging-api.example.com/v1
    description: Staging
  - url: http://localhost:3000/v1
    description: Development

tags:
  - name: Users
    description: 사용자 관리 API
  - name: Orders
    description: 주문 관리 API
  - name: Products
    description: 상품 관리 API

security:
  - bearerAuth: []
```

### 엔드포인트 문서화

```yaml
paths:
  /users:
    get:
      tags: [Users]
      summary: 사용자 목록 조회
      description: |
        페이지네이션이 적용된 사용자 목록을 반환합니다.

        ### 필터링
        - `role`: 역할별 필터링 (admin, user, guest)
        - `status`: 상태별 필터링 (active, inactive)

        ### 정렬
        - `sort`: 정렬 기준 (createdAt, name, email)
        - `order`: 정렬 방향 (asc, desc)
      operationId: getUsers
      parameters:
        - name: page
          in: query
          description: 페이지 번호
          schema:
            type: integer
            minimum: 1
            default: 1
        - name: limit
          in: query
          description: 페이지당 항목 수
          schema:
            type: integer
            minimum: 1
            maximum: 100
            default: 20
        - name: role
          in: query
          description: 역할 필터
          schema:
            type: string
            enum: [admin, user, guest]
        - name: search
          in: query
          description: 검색어 (이름, 이메일)
          schema:
            type: string
      responses:
        '200':
          description: 성공
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/UserListResponse'
              example:
                data:
                  - id: "550e8400-e29b-41d4-a716-446655440000"
                    name: "John Doe"
                    email: "john@example.com"
                    role: "user"
                    createdAt: "2025-01-10T12:00:00Z"
                meta:
                  page: 1
                  limit: 20
                  total: 150
                  totalPages: 8
        '401':
          $ref: '#/components/responses/Unauthorized'
        '403':
          $ref: '#/components/responses/Forbidden'

    post:
      tags: [Users]
      summary: 사용자 생성
      description: 새로운 사용자를 생성합니다.
      operationId: createUser
      requestBody:
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/CreateUserRequest'
            examples:
              basic:
                summary: 기본 사용자 생성
                value:
                  name: "Jane Doe"
                  email: "jane@example.com"
                  password: "SecurePass123!"
              admin:
                summary: 관리자 생성
                value:
                  name: "Admin User"
                  email: "admin@example.com"
                  password: "AdminPass456!"
                  role: "admin"
      responses:
        '201':
          description: 생성 성공
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/User'
        '400':
          $ref: '#/components/responses/BadRequest'
        '409':
          description: 이메일 중복
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/Error'
              example:
                error:
                  code: "EMAIL_EXISTS"
                  message: "이미 등록된 이메일입니다."
```

### 컴포넌트 정의

```yaml
components:
  schemas:
    User:
      type: object
      required: [id, name, email, role, createdAt]
      properties:
        id:
          type: string
          format: uuid
          description: 사용자 고유 ID
        name:
          type: string
          minLength: 1
          maxLength: 100
          description: 사용자 이름
        email:
          type: string
          format: email
          description: 이메일 주소
        role:
          type: string
          enum: [admin, user, guest]
          description: 사용자 역할
        avatar:
          type: string
          format: uri
          nullable: true
          description: 프로필 이미지 URL
        createdAt:
          type: string
          format: date-time
          description: 생성 시간
        updatedAt:
          type: string
          format: date-time
          description: 수정 시간

    CreateUserRequest:
      type: object
      required: [name, email, password]
      properties:
        name:
          type: string
          minLength: 1
          maxLength: 100
        email:
          type: string
          format: email
        password:
          type: string
          minLength: 8
          maxLength: 100
          description: 최소 8자, 대문자, 소문자, 숫자 포함
        role:
          type: string
          enum: [admin, user, guest]
          default: user

    Error:
      type: object
      required: [error]
      properties:
        error:
          type: object
          required: [code, message]
          properties:
            code:
              type: string
            message:
              type: string
            details:
              type: array
              items:
                type: object
                properties:
                  field:
                    type: string
                  message:
                    type: string

  responses:
    Unauthorized:
      description: 인증 실패
      content:
        application/json:
          schema:
            $ref: '#/components/schemas/Error'
          example:
            error:
              code: "UNAUTHORIZED"
              message: "유효하지 않은 인증 토큰입니다."

    Forbidden:
      description: 권한 없음
      content:
        application/json:
          schema:
            $ref: '#/components/schemas/Error'
          example:
            error:
              code: "FORBIDDEN"
              message: "이 작업을 수행할 권한이 없습니다."

    BadRequest:
      description: 잘못된 요청
      content:
        application/json:
          schema:
            $ref: '#/components/schemas/Error'

  securitySchemes:
    bearerAuth:
      type: http
      scheme: bearer
      bearerFormat: JWT
      description: JWT 토큰을 사용한 인증
```

## 예제 코드 생성

```typescript
// examples/users.ts

/**
 * 사용자 목록 조회
 */
async function getUsers() {
  const response = await fetch('https://api.example.com/v1/users?page=1&limit=20', {
    headers: {
      'Authorization': 'Bearer YOUR_TOKEN',
      'Content-Type': 'application/json',
    },
  });
  return response.json();
}

/**
 * 사용자 생성
 */
async function createUser(userData: CreateUserRequest) {
  const response = await fetch('https://api.example.com/v1/users', {
    method: 'POST',
    headers: {
      'Authorization': 'Bearer YOUR_TOKEN',
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(userData),
  });
  return response.json();
}

// cURL 예제
/*
# 사용자 목록 조회
curl -X GET "https://api.example.com/v1/users?page=1&limit=20" \
  -H "Authorization: Bearer YOUR_TOKEN"

# 사용자 생성
curl -X POST "https://api.example.com/v1/users" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "John Doe", "email": "john@example.com", "password": "SecurePass123!"}'
*/
```

## 출력 형식

```
📚 API 문서 생성 완료

OpenAPI 버전: 3.1.0
엔드포인트: 24개
스키마: 15개

생성된 파일:
- docs/openapi.yaml (스키마)
- docs/api-reference.html (Redoc)
- docs/swagger-ui/ (Swagger UI)
- docs/examples/ (예제 코드)

문서 접근:
- Swagger UI: http://localhost:3000/docs
- Redoc: http://localhost:3000/redoc
- OpenAPI JSON: http://localhost:3000/openapi.json

커버리지:
- 모든 엔드포인트 문서화: ✅
- 요청/응답 예제: 24/24
- 에러 응답: 모두 정의됨

Lint 결과:
✅ OpenAPI 스펙 검증 통과
⚠️ 1건의 경고: 일부 파라미터 설명 누락
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/openapi.yaml",
        "command": "npx @redocly/cli lint docs/openapi.yaml"
      }
    ]
  }
}
```

## 관련 명령어

- `/api-designer` - API 설계
- `/api-client-gen` - 클라이언트 생성
- `/doc-readme` - README 문서
