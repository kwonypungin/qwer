---
name: mcp-context7
description: "Context7 MCP 통합. 라이브러리/프레임워크 최신 문서 검색, 버전별 API 참조, 실시간 문서 조회. Use for documentation lookup. Keywords: context7, docs, documentation, library, framework, api-reference."
---

# Context7 MCP Integration

Context7 MCP를 활용하여 최신 라이브러리 문서를 검색하고 참조합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: doc-searcher
    trigger: 문서 검색 시
    role: 라이브러리 문서 검색 및 필터링

  - name: version-matcher
    trigger: 버전 확인 시
    role: 프로젝트 버전과 문서 버전 매칭

  - name: example-extractor
    trigger: 예제 추출 시
    role: 코드 예제 추출 및 적용
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "context7": {
      "command": "npx",
      "args": ["-y", "@anthropic/context7-mcp"],
      "env": {
        "CONTEXT7_API_KEY": "${CONTEXT7_API_KEY}"
      }
    }
  }
}
```

## 활용 패턴

```typescript
// Context7 MCP 도구 활용 패턴
interface Context7Query {
  library: string;        // 라이브러리 이름 (react, nextjs, prisma 등)
  version?: string;       // 특정 버전 (latest, 14.0, ^5.0)
  topic?: string;         // 주제 (hooks, routing, api)
  includeExamples?: boolean;
}

// 사용 시나리오
const scenarios = {
  // 1. 최신 API 확인
  checkLatestAPI: {
    query: "resolve library-id nextjs",
    followUp: "search-docs [library-id] App Router migration"
  },

  // 2. 특정 버전 문서
  versionSpecific: {
    query: "resolve library-id react@18",
    followUp: "get-docs [library-id] useTransition"
  },

  // 3. 에러 해결
  errorResolution: {
    query: "search-docs [library-id] hydration mismatch error",
    context: "Next.js 14 App Router 환경"
  },

  // 4. 마이그레이션 가이드
  migration: {
    query: "get-docs [library-id] migration guide v13 to v14",
    output: "단계별 마이그레이션 절차"
  }
};
```

## 프로젝트 버전 감지

```typescript
// src/utils/version-detector.ts
import { readFileSync, existsSync } from 'fs';
import { join } from 'path';

interface ProjectDependencies {
  dependencies: Record<string, string>;
  devDependencies: Record<string, string>;
}

export function detectProjectVersions(projectPath: string): ProjectDependencies {
  const packageJsonPath = join(projectPath, 'package.json');

  if (!existsSync(packageJsonPath)) {
    return { dependencies: {}, devDependencies: {} };
  }

  const packageJson = JSON.parse(readFileSync(packageJsonPath, 'utf-8'));

  return {
    dependencies: packageJson.dependencies || {},
    devDependencies: packageJson.devDependencies || {}
  };
}

// 주요 프레임워크 버전 추출
export function getFrameworkVersions(deps: ProjectDependencies) {
  const frameworks = [
    'react', 'next', 'vue', 'nuxt', 'svelte', 'angular',
    'express', 'fastify', 'nestjs', 'prisma', 'drizzle'
  ];

  const versions: Record<string, string> = {};

  for (const fw of frameworks) {
    const version = deps.dependencies[fw] || deps.devDependencies[fw];
    if (version) {
      versions[fw] = version.replace(/[\^~]/, '');
    }
  }

  return versions;
}

// Context7 쿼리 생성
export function buildContext7Query(
  library: string,
  version: string,
  topic: string
): string {
  return `${library}@${version} ${topic}`;
}
```

## 문서 캐싱

```typescript
// src/utils/doc-cache.ts
import { LRUCache } from 'lru-cache';

interface CachedDoc {
  content: string;
  version: string;
  fetchedAt: Date;
  examples: string[];
}

const docCache = new LRUCache<string, CachedDoc>({
  max: 100,
  ttl: 1000 * 60 * 60 * 24, // 24시간
});

export function getCachedDoc(key: string): CachedDoc | undefined {
  return docCache.get(key);
}

export function setCachedDoc(key: string, doc: CachedDoc): void {
  docCache.set(key, doc);
}

export function generateCacheKey(library: string, version: string, topic: string): string {
  return `${library}:${version}:${topic}`.toLowerCase();
}
```

## 워크플로우 통합

```yaml
# 문서 기반 개발 워크플로우
workflow:
  name: context7-assisted-development

  steps:
    - name: detect-stack
      action: 프로젝트 기술 스택 감지
      output: frameworks[], versions{}

    - name: resolve-libraries
      action: Context7에서 라이브러리 ID 확인
      tools:
        - resolve library-id [framework]

    - name: fetch-relevant-docs
      action: 현재 작업 관련 문서 조회
      tools:
        - search-docs [library-id] [current-task-topic]

    - name: inject-context
      action: 관련 문서를 컨텍스트에 주입
      output: enhanced-context

    - name: implement
      action: 문서 기반 구현
      context: enhanced-context
```

## 자동 문서 조회 트리거

```typescript
// 특정 패턴 감지 시 자동으로 Context7 조회
const autoQueryTriggers = {
  // 에러 메시지 패턴
  errorPatterns: [
    /Error: (.*) is not defined/,
    /TypeError: Cannot read property/,
    /Hydration failed/,
    /Module not found/,
  ],

  // API 사용 패턴
  apiPatterns: [
    /use[A-Z]\w+/,           // React hooks
    /app\/.*\/page\.tsx/,    // Next.js App Router
    /prisma\.\w+\./,         // Prisma queries
  ],

  // 설정 파일 패턴
  configPatterns: [
    /next\.config\./,
    /tailwind\.config\./,
    /tsconfig\.json/,
  ]
};

// 트리거 처리
function handleAutoQuery(pattern: string, context: string): string {
  // Context7 MCP 호출하여 관련 문서 조회
  return `Detected pattern: ${pattern}\nFetching relevant documentation...`;
}
```

## 출력 형식

```
📚 Context7 문서 조회 완료

프로젝트 스택:
├── Next.js: 14.1.0
├── React: 18.2.0
├── Prisma: 5.8.0
└── TypeScript: 5.3.0

조회된 문서:
┌─────────────────────────────────────┐
│ Next.js App Router - Server Actions │
├─────────────────────────────────────┤
│ 버전: 14.1.0                        │
│ 주제: Server Actions & Mutations    │
│ 관련성: ★★★★★                      │
└─────────────────────────────────────┘

핵심 내용:
• Server Actions는 'use server' 지시문 사용
• form action에 직접 바인딩 가능
• revalidatePath/revalidateTag로 캐시 무효화

코드 예제:
\`\`\`typescript
'use server'

export async function createPost(formData: FormData) {
  const title = formData.get('title')
  await db.post.create({ data: { title } })
  revalidatePath('/posts')
}
\`\`\`

관련 문서:
- Data Fetching in App Router
- Caching and Revalidating
- Error Handling
```

## 관련 명령어

- `/mcp-sequential-thinking` - 순차적 사고
- `/mcp-memory` - 메모리 관리
- `/context-inject` - 컨텍스트 주입
