---
name: api-versioning
description: "API 버전 관리 전략 구현. URL/Header/Query 버전닝, 마이그레이션 가이드, 호환성 관리. Use for API versioning, migration, backward compatibility. Keywords: version, v1, v2, migration, deprecation, backward-compatible."
---

# API Versioning

API 버전 관리 전략을 설계하고 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: version-analyzer
    trigger: 기존 API 분석 시
    role: Breaking change 감지, 호환성 분석

  - name: migration-generator
    trigger: 버전 마이그레이션 시
    role: 마이그레이션 가이드 및 코드 생성
```

## 실행 컨텍스트

### 자동 로드 파일
- `openapi.yaml` - 현재 API 스펙
- `docs/api-changelog.md` - API 변경 이력

## 버전닝 전략

### 1. URL Path 버전닝 (권장)

```
/api/v1/users
/api/v2/users
```

```typescript
// routes/index.ts
import v1Routes from './v1';
import v2Routes from './v2';

app.use('/api/v1', v1Routes);
app.use('/api/v2', v2Routes);
```

### 2. Header 버전닝

```
GET /api/users
Accept: application/vnd.api+json; version=2
```

```typescript
// middleware/version.ts
export function versionMiddleware(req, res, next) {
  const accept = req.headers['accept'] || '';
  const match = accept.match(/version=(\d+)/);
  req.apiVersion = match ? parseInt(match[1]) : 1;
  next();
}
```

### 3. Query Parameter 버전닝

```
GET /api/users?version=2
```

## Breaking Change 감지

```yaml
breakingChanges:
  - type: removed_endpoint
    severity: critical
    description: 엔드포인트 제거

  - type: removed_field
    severity: high
    description: 응답 필드 제거

  - type: type_change
    severity: high
    description: 필드 타입 변경

  - type: required_field_added
    severity: medium
    description: 필수 필드 추가

  - type: enum_value_removed
    severity: medium
    description: enum 값 제거
```

## 마이그레이션 가이드 템플릿

```markdown
# API v1 → v2 마이그레이션 가이드

## Breaking Changes

### 1. User 엔드포인트 변경

**Before (v1):**
```json
GET /api/v1/users/:id
{
  "id": "123",
  "name": "John Doe",
  "email": "john@example.com"
}
```

**After (v2):**
```json
GET /api/v2/users/:id
{
  "id": "123",
  "profile": {
    "firstName": "John",
    "lastName": "Doe"
  },
  "contact": {
    "email": "john@example.com"
  }
}
```

### 마이그레이션 코드

```typescript
// v1 응답을 v2 형식으로 변환
function migrateUserV1ToV2(v1User) {
  const [firstName, ...rest] = v1User.name.split(' ');
  return {
    id: v1User.id,
    profile: {
      firstName,
      lastName: rest.join(' '),
    },
    contact: {
      email: v1User.email,
    },
  };
}
```

## Deprecation 일정

| 버전 | 상태 | Sunset 날짜 |
|------|------|-------------|
| v1 | Deprecated | 2025-06-01 |
| v2 | Current | - |
```

## 출력 형식

```
🔄 API 버전 관리 설정 완료

전략: URL Path Versioning

변경 분석:
- Breaking Changes: 3개
- Non-breaking Changes: 7개
- Deprecations: 2개

생성된 파일:
- src/routes/v2/index.ts
- docs/migration-v1-to-v2.md
- openapi-v2.yaml

권장사항:
⚠️ /api/v1/users의 'name' 필드 제거는 Breaking Change
📝 마이그레이션 가이드 작성 완료
🗓️ v1 Sunset 날짜: 2025-06-01
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Edit:**/openapi*.yaml",
        "command": "node scripts/check-breaking-changes.js"
      }
    ]
  }
}
```

## 관련 명령어

- `/api-designer` - API 설계
- `/doc-changelog` - 변경 이력 문서화
- `/doc-api` - API 문서 생성
