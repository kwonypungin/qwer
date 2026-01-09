---
name: api-client-gen
description: "API 클라이언트 코드 자동 생성. OpenAPI/GraphQL 스키마에서 TypeScript, Python, Go 클라이언트 생성. Use for SDK generation, API client code. Keywords: client, sdk, codegen, openapi, typescript, fetch, axios."
---

# API Client Generator

OpenAPI 또는 GraphQL 스키마에서 타입 안전한 API 클라이언트를 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: codegen-typescript
    trigger: TypeScript 클라이언트 요청 시
    role: 타입 안전한 fetch/axios 클라이언트 생성

  - name: codegen-validator
    trigger: 생성된 코드 검증 시
    role: 생성된 클라이언트 타입 체크 및 테스트
```

## 실행 컨텍스트

### 자동 로드 파일
- `openapi.yaml` 또는 `schema.graphql`
- `conductor/tech-stack.md` - 언어/프레임워크 확인

## 워크플로우

### 1. 스키마 파싱

```
지원 포맷:
- OpenAPI 3.0/3.1
- Swagger 2.0
- GraphQL SDL
- JSON Schema
```

### 2. 코드 생성 옵션

```yaml
options:
  language: typescript|python|go|java|kotlin|swift
  httpClient: fetch|axios|got|httpx|requests
  features:
    - typeGeneration
    - responseValidation
    - errorHandling
    - retryLogic
    - caching
    - pagination
```

### 3. TypeScript 클라이언트 예시

```typescript
// generated/api-client.ts
export interface User {
  id: string;
  name: string;
  email: string;
}

export interface ApiResponse<T> {
  data: T;
  meta?: { total: number; page: number };
}

export class ApiClient {
  private baseUrl: string;
  private headers: Record<string, string>;

  constructor(config: ApiConfig) {
    this.baseUrl = config.baseUrl;
    this.headers = {
      'Content-Type': 'application/json',
      ...config.headers,
    };
  }

  async getUsers(params?: GetUsersParams): Promise<ApiResponse<User[]>> {
    const url = new URL(`${this.baseUrl}/users`);
    if (params?.page) url.searchParams.set('page', String(params.page));

    const response = await fetch(url, { headers: this.headers });
    if (!response.ok) throw new ApiError(response);

    return response.json();
  }

  async createUser(data: CreateUserInput): Promise<User> {
    const response = await fetch(`${this.baseUrl}/users`, {
      method: 'POST',
      headers: this.headers,
      body: JSON.stringify(data),
    });
    if (!response.ok) throw new ApiError(response);

    return response.json();
  }
}
```

### 4. React Query 훅 생성 (옵션)

```typescript
// generated/hooks.ts
export function useUsers(params?: GetUsersParams) {
  return useQuery({
    queryKey: ['users', params],
    queryFn: () => apiClient.getUsers(params),
  });
}

export function useCreateUser() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (data: CreateUserInput) => apiClient.createUser(data),
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['users'] }),
  });
}
```

## 출력 형식

```
🔧 API 클라이언트 생성 완료

언어: TypeScript
HTTP 클라이언트: fetch

생성된 파일:
- src/api/client.ts (메인 클라이언트)
- src/api/types.ts (타입 정의)
- src/api/hooks.ts (React Query 훅)
- src/api/errors.ts (에러 클래스)

타입 통계:
- 인터페이스: 15개
- 엔드포인트: 8개
- 훅: 8개

검증:
✅ TypeScript 컴파일 성공
✅ 런타임 타입 검증 포함
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/api/client.ts",
        "command": "npx tsc --noEmit src/api/*.ts"
      }
    ]
  }
}
```

## 관련 명령어

- `/api-designer` - API 설계
- `/api-mock-server` - 목 서버 생성
- `/test-contract` - 계약 테스트 생성
