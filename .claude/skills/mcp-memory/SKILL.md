---
name: mcp-memory
description: "Memory MCP 통합. 세션 간 정보 유지, 장기 기억, 사용자 선호도 저장, 프로젝트 컨텍스트 관리. Use for persistent memory. Keywords: memory, persistence, session, context, recall, knowledge-base."
---

# Memory MCP Integration

세션 간 정보를 유지하고 장기 기억을 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: memory-writer
    trigger: 정보 저장 시
    role: 중요 정보 추출 및 저장

  - name: memory-retriever
    trigger: 정보 조회 시
    role: 관련 기억 검색 및 조합

  - name: memory-optimizer
    trigger: 메모리 정리 시
    role: 오래된 정보 정리 및 통합
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "memory": {
      "command": "npx",
      "args": ["-y", "@anthropic/memory-mcp"],
      "env": {
        "MEMORY_STORAGE_PATH": "${HOME}/.claude/memory"
      }
    }
  }
}
```

## 메모리 구조

```typescript
// src/memory/types.ts
interface Memory {
  id: string;
  type: MemoryType;
  content: string;
  metadata: MemoryMetadata;
  embedding?: number[];
  createdAt: Date;
  lastAccessedAt: Date;
  accessCount: number;
  importance: number;  // 0-1
}

type MemoryType =
  | 'fact'           // 사실 정보
  | 'preference'     // 사용자 선호
  | 'decision'       // 결정 사항
  | 'code_pattern'   // 코드 패턴
  | 'project_info'   // 프로젝트 정보
  | 'conversation'   // 대화 요약
  | 'error_solution' // 에러 해결책
  | 'workflow';      // 워크플로우

interface MemoryMetadata {
  project?: string;
  tags: string[];
  source: string;
  confidence: number;
  relatedMemories: string[];
}

// 메모리 계층
interface MemoryHierarchy {
  // 작업 메모리 (현재 세션)
  working: Memory[];

  // 단기 메모리 (최근 대화)
  shortTerm: Memory[];

  // 장기 메모리 (영구 저장)
  longTerm: Memory[];

  // 에피소드 메모리 (특정 이벤트)
  episodic: Memory[];

  // 의미 메모리 (개념, 지식)
  semantic: Memory[];
}
```

## 메모리 관리 클래스

```typescript
// src/memory/manager.ts
import { v4 as uuidv4 } from 'uuid';

class MemoryManager {
  private memories: Map<string, Memory> = new Map();
  private index: Map<string, Set<string>> = new Map(); // tag -> memory ids

  // 메모리 저장
  async store(
    content: string,
    type: MemoryType,
    options: Partial<MemoryMetadata> = {}
  ): Promise<Memory> {
    const memory: Memory = {
      id: uuidv4(),
      type,
      content,
      metadata: {
        tags: options.tags || [],
        source: options.source || 'conversation',
        confidence: options.confidence || 1.0,
        relatedMemories: options.relatedMemories || [],
        project: options.project
      },
      createdAt: new Date(),
      lastAccessedAt: new Date(),
      accessCount: 0,
      importance: this.calculateImportance(content, type)
    };

    this.memories.set(memory.id, memory);
    this.updateIndex(memory);

    // MCP 도구 호출
    // await mcpCall('memory', 'store', { memory });

    return memory;
  }

  // 메모리 검색
  async recall(
    query: string,
    options: {
      type?: MemoryType;
      project?: string;
      tags?: string[];
      limit?: number;
      minImportance?: number;
    } = {}
  ): Promise<Memory[]> {
    const { type, project, tags, limit = 10, minImportance = 0 } = options;

    let results = Array.from(this.memories.values());

    // 필터링
    if (type) results = results.filter(m => m.type === type);
    if (project) results = results.filter(m => m.metadata.project === project);
    if (tags?.length) {
      results = results.filter(m =>
        tags.some(tag => m.metadata.tags.includes(tag))
      );
    }
    results = results.filter(m => m.importance >= minImportance);

    // 관련성 점수 계산 (간단한 키워드 매칭)
    const scored = results.map(m => ({
      memory: m,
      score: this.calculateRelevance(query, m)
    }));

    // 정렬 및 제한
    scored.sort((a, b) => b.score - a.score);
    return scored.slice(0, limit).map(s => {
      s.memory.lastAccessedAt = new Date();
      s.memory.accessCount++;
      return s.memory;
    });
  }

  // 중요도 계산
  private calculateImportance(content: string, type: MemoryType): number {
    const typeWeights: Record<MemoryType, number> = {
      decision: 0.9,
      error_solution: 0.85,
      preference: 0.8,
      project_info: 0.75,
      code_pattern: 0.7,
      workflow: 0.65,
      fact: 0.5,
      conversation: 0.3
    };

    let importance = typeWeights[type] || 0.5;

    // 내용 길이에 따른 가중치
    if (content.length > 500) importance += 0.1;

    // 키워드에 따른 가중치
    const importantKeywords = ['중요', 'critical', 'always', 'never', 'must', '필수'];
    if (importantKeywords.some(kw => content.toLowerCase().includes(kw))) {
      importance += 0.15;
    }

    return Math.min(importance, 1.0);
  }

  // 관련성 계산
  private calculateRelevance(query: string, memory: Memory): number {
    const queryWords = query.toLowerCase().split(/\s+/);
    const contentWords = memory.content.toLowerCase().split(/\s+/);

    const matches = queryWords.filter(w => contentWords.includes(w));
    const wordScore = matches.length / queryWords.length;

    const tagMatches = memory.metadata.tags.filter(t =>
      queryWords.some(w => t.toLowerCase().includes(w))
    );
    const tagScore = tagMatches.length / Math.max(memory.metadata.tags.length, 1);

    const recencyScore = this.calculateRecency(memory.lastAccessedAt);
    const frequencyScore = Math.min(memory.accessCount / 10, 1);

    return (
      wordScore * 0.4 +
      tagScore * 0.2 +
      memory.importance * 0.2 +
      recencyScore * 0.1 +
      frequencyScore * 0.1
    );
  }

  private calculateRecency(date: Date): number {
    const hoursSince = (Date.now() - date.getTime()) / (1000 * 60 * 60);
    return Math.max(0, 1 - hoursSince / (24 * 30)); // 30일 기준 감소
  }

  // 인덱스 업데이트
  private updateIndex(memory: Memory): void {
    for (const tag of memory.metadata.tags) {
      if (!this.index.has(tag)) {
        this.index.set(tag, new Set());
      }
      this.index.get(tag)!.add(memory.id);
    }
  }

  // 메모리 정리 (오래된/중요도 낮은 항목)
  async cleanup(options: {
    maxAge?: number;      // 일 단위
    minImportance?: number;
    maxCount?: number;
  } = {}): Promise<number> {
    const { maxAge = 90, minImportance = 0.2, maxCount = 10000 } = options;
    const cutoffDate = new Date(Date.now() - maxAge * 24 * 60 * 60 * 1000);

    let removed = 0;

    for (const [id, memory] of this.memories) {
      const shouldRemove =
        memory.lastAccessedAt < cutoffDate &&
        memory.importance < minImportance;

      if (shouldRemove) {
        this.memories.delete(id);
        removed++;
      }
    }

    // 최대 개수 초과 시 중요도 낮은 것부터 삭제
    if (this.memories.size > maxCount) {
      const sorted = Array.from(this.memories.values())
        .sort((a, b) => a.importance - b.importance);

      for (const memory of sorted.slice(0, this.memories.size - maxCount)) {
        this.memories.delete(memory.id);
        removed++;
      }
    }

    return removed;
  }
}

export const memoryManager = new MemoryManager();
```

## 자동 메모리 저장 패턴

```typescript
// 대화에서 자동으로 중요 정보 추출 및 저장
const autoMemoryPatterns = {
  // 사용자 선호도
  preference: [
    /(?:저는|나는|I)\s+(?:선호|prefer|like).+/i,
    /항상.+(?:사용|쓰|use)/i,
    /(?:절대|never).+(?:하지|않|don't)/i,
  ],

  // 프로젝트 결정
  decision: [
    /(?:결정|decided|choose|선택).+(?:으로|to|할)/i,
    /(?:사용하기로|going to use|will use)/i,
    /(?:아키텍처|architecture|구조).+(?:로|as)/i,
  ],

  // 에러 해결
  errorSolution: [
    /(?:해결|fixed|solved|resolved)/i,
    /(?:문제|error|bug|issue).+(?:였|was|because)/i,
  ],

  // 코드 패턴
  codePattern: [
    /(?:패턴|pattern|관례|convention)/i,
    /(?:항상|always).+(?:코드|code)/i,
  ]
};

function detectAndStoreMemory(message: string): void {
  for (const [type, patterns] of Object.entries(autoMemoryPatterns)) {
    for (const pattern of patterns) {
      if (pattern.test(message)) {
        memoryManager.store(message, type as MemoryType, {
          source: 'auto-detect',
          tags: [type]
        });
        break;
      }
    }
  }
}
```

## 출력 형식

```
🧠 Memory 관리 현황

저장된 메모리:
├── 총 항목: 1,247개
├── 프로젝트별:
│   ├── my-app: 523개
│   ├── api-server: 312개
│   └── shared: 412개
└── 타입별:
    ├── 사용자 선호: 89개
    ├── 프로젝트 결정: 156개
    ├── 에러 해결책: 234개
    └── 코드 패턴: 178개

최근 조회된 메모리:
┌─────────────────────────────────────────┐
│ "React Query v5 사용, staleTime 5분"   │
│ 타입: preference | 중요도: 0.85        │
│ 마지막 접근: 2시간 전                   │
├─────────────────────────────────────────┤
│ "API 응답은 camelCase로 통일"          │
│ 타입: decision | 중요도: 0.9           │
│ 마지막 접근: 1일 전                     │
└─────────────────────────────────────────┘

컨텍스트 주입 권장:
- "TypeScript strict 모드 필수" (preference)
- "Prisma 스키마 변경 시 마이그레이션 필수" (workflow)
- "테스트 커버리지 80% 이상 유지" (decision)
```

## 관련 명령어

- `/mcp-context7` - 문서 조회
- `/context-checkpoint` - 체크포인트
- `/context-summary` - 요약
