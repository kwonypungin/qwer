---
name: mcp-taskmaster
description: "Taskmaster MCP 통합. 복잡한 작업 분해, PRD 기반 태스크 생성, 의존성 관리, 진행 추적. Use for task management. Keywords: taskmaster, task, prd, breakdown, dependency, project-management."
---

# Taskmaster MCP Integration

복잡한 작업을 체계적으로 분해하고 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: task-analyzer
    trigger: PRD 분석 시
    role: 요구사항에서 태스크 추출

  - name: dependency-resolver
    trigger: 의존성 분석 시
    role: 태스크 간 의존성 파악

  - name: progress-tracker
    trigger: 진행 추적 시
    role: 완료 상태 및 블로커 관리
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "taskmaster": {
      "command": "npx",
      "args": ["-y", "@anthropic/taskmaster-mcp"],
      "env": {
        "TASKMASTER_STORAGE": "${PROJECT_ROOT}/.taskmaster"
      }
    }
  }
}
```

## 태스크 구조

```typescript
// src/taskmaster/types.ts
interface Task {
  id: string;
  title: string;
  description: string;
  status: TaskStatus;
  priority: Priority;
  complexity: Complexity;
  estimatedHours?: number;
  dependencies: string[];  // 의존하는 태스크 ID
  subtasks: Task[];
  assignee?: string;
  labels: string[];
  metadata: TaskMetadata;
  createdAt: Date;
  updatedAt: Date;
  completedAt?: Date;
}

type TaskStatus =
  | 'backlog'
  | 'todo'
  | 'in_progress'
  | 'review'
  | 'blocked'
  | 'done'
  | 'cancelled';

type Priority = 'critical' | 'high' | 'medium' | 'low';
type Complexity = 'trivial' | 'simple' | 'moderate' | 'complex' | 'epic';

interface TaskMetadata {
  source: 'prd' | 'manual' | 'decomposition' | 'bug' | 'improvement';
  prdSection?: string;
  acceptanceCriteria: string[];
  technicalNotes?: string;
  testCases?: string[];
}

// 프로젝트 구조
interface Project {
  id: string;
  name: string;
  description: string;
  tasks: Task[];
  milestones: Milestone[];
  currentPhase: string;
}

interface Milestone {
  id: string;
  name: string;
  targetDate: Date;
  taskIds: string[];
  progress: number; // 0-100
}
```

## PRD 파서

```typescript
// src/taskmaster/prd-parser.ts
interface PRDSection {
  title: string;
  content: string;
  requirements: Requirement[];
}

interface Requirement {
  id: string;
  type: 'functional' | 'non-functional' | 'technical';
  description: string;
  priority: Priority;
  acceptanceCriteria: string[];
}

class PRDParser {
  parse(prdContent: string): PRDSection[] {
    const sections: PRDSection[] = [];
    const sectionRegex = /^##\s+(.+)$/gm;

    let match;
    let lastIndex = 0;

    while ((match = sectionRegex.exec(prdContent)) !== null) {
      if (lastIndex > 0) {
        const content = prdContent.slice(lastIndex, match.index).trim();
        sections[sections.length - 1].content = content;
        sections[sections.length - 1].requirements = this.extractRequirements(content);
      }

      sections.push({
        title: match[1],
        content: '',
        requirements: []
      });

      lastIndex = match.index + match[0].length;
    }

    // 마지막 섹션 처리
    if (sections.length > 0) {
      const content = prdContent.slice(lastIndex).trim();
      sections[sections.length - 1].content = content;
      sections[sections.length - 1].requirements = this.extractRequirements(content);
    }

    return sections;
  }

  private extractRequirements(content: string): Requirement[] {
    const requirements: Requirement[] = [];
    const lines = content.split('\n');

    for (const line of lines) {
      // "- [ ] 요구사항" 또는 "* 요구사항" 패턴
      const match = line.match(/^[-*]\s*(?:\[.\])?\s*(.+)$/);
      if (match) {
        requirements.push({
          id: `req-${requirements.length + 1}`,
          type: this.determineType(match[1]),
          description: match[1],
          priority: this.determinePriority(match[1]),
          acceptanceCriteria: []
        });
      }
    }

    return requirements;
  }

  private determineType(text: string): Requirement['type'] {
    if (/성능|performance|속도|latency/i.test(text)) return 'non-functional';
    if (/아키텍처|구조|패턴|architecture/i.test(text)) return 'technical';
    return 'functional';
  }

  private determinePriority(text: string): Priority {
    if (/필수|must|critical|중요/i.test(text)) return 'critical';
    if (/should|높|high/i.test(text)) return 'high';
    if (/could|낮|low/i.test(text)) return 'low';
    return 'medium';
  }

  // PRD에서 태스크 생성
  generateTasks(sections: PRDSection[]): Task[] {
    const tasks: Task[] = [];

    for (const section of sections) {
      for (const req of section.requirements) {
        const task = this.requirementToTask(req, section.title);
        tasks.push(task);

        // 복잡한 요구사항은 서브태스크로 분해
        if (req.description.length > 100 || req.acceptanceCriteria.length > 3) {
          task.subtasks = this.decomposeTask(task);
        }
      }
    }

    // 의존성 분석
    this.analyzeDependencies(tasks);

    return tasks;
  }

  private requirementToTask(req: Requirement, sectionTitle: string): Task {
    return {
      id: `task-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`,
      title: this.generateTaskTitle(req.description),
      description: req.description,
      status: 'backlog',
      priority: req.priority,
      complexity: this.estimateComplexity(req),
      dependencies: [],
      subtasks: [],
      labels: [sectionTitle, req.type],
      metadata: {
        source: 'prd',
        prdSection: sectionTitle,
        acceptanceCriteria: req.acceptanceCriteria
      },
      createdAt: new Date(),
      updatedAt: new Date()
    };
  }

  private generateTaskTitle(description: string): string {
    // 첫 50자 또는 첫 문장
    const firstSentence = description.split(/[.!?]/)[0];
    return firstSentence.length > 50
      ? firstSentence.slice(0, 47) + '...'
      : firstSentence;
  }

  private estimateComplexity(req: Requirement): Complexity {
    const wordCount = req.description.split(/\s+/).length;
    const criteriaCount = req.acceptanceCriteria.length;

    if (wordCount > 100 || criteriaCount > 5) return 'epic';
    if (wordCount > 50 || criteriaCount > 3) return 'complex';
    if (wordCount > 25 || criteriaCount > 1) return 'moderate';
    if (wordCount > 10) return 'simple';
    return 'trivial';
  }

  private decomposeTask(task: Task): Task[] {
    // AI 기반 분해 로직 (MCP 호출)
    return [];
  }

  private analyzeDependencies(tasks: Task[]): void {
    // 의존성 키워드 패턴
    const dependencyPatterns = [
      /(?:after|following|depends on|requires)\s+(.+)/i,
      /(.+)(?:가 완료된 후|이후에)/,
    ];

    for (const task of tasks) {
      for (const pattern of dependencyPatterns) {
        const match = task.description.match(pattern);
        if (match) {
          // 다른 태스크에서 매칭되는 것 찾기
          const dependentTask = tasks.find(t =>
            t.title.toLowerCase().includes(match[1].toLowerCase())
          );
          if (dependentTask) {
            task.dependencies.push(dependentTask.id);
          }
        }
      }
    }
  }
}

export const prdParser = new PRDParser();
```

## 태스크 관리

```typescript
// src/taskmaster/manager.ts
class TaskManager {
  private tasks: Map<string, Task> = new Map();

  // 다음 작업할 태스크 추천
  getNextTask(): Task | null {
    const available = Array.from(this.tasks.values())
      .filter(t => t.status === 'todo')
      .filter(t => this.areDependenciesMet(t));

    if (available.length === 0) return null;

    // 우선순위와 의존성 기반 정렬
    available.sort((a, b) => {
      const priorityOrder = { critical: 0, high: 1, medium: 2, low: 3 };
      return priorityOrder[a.priority] - priorityOrder[b.priority];
    });

    return available[0];
  }

  private areDependenciesMet(task: Task): boolean {
    return task.dependencies.every(depId => {
      const dep = this.tasks.get(depId);
      return dep?.status === 'done';
    });
  }

  // 의존성 그래프 생성
  getDependencyGraph(): string {
    const lines: string[] = ['```mermaid', 'graph TD'];

    for (const task of this.tasks.values()) {
      const nodeId = task.id.replace(/-/g, '_');
      const label = task.title.slice(0, 30);
      lines.push(`  ${nodeId}["${label}"]`);

      for (const depId of task.dependencies) {
        const depNodeId = depId.replace(/-/g, '_');
        lines.push(`  ${depNodeId} --> ${nodeId}`);
      }
    }

    lines.push('```');
    return lines.join('\n');
  }

  // 진행 상황 요약
  getProgressSummary(): {
    total: number;
    byStatus: Record<TaskStatus, number>;
    blockedTasks: Task[];
    completionRate: number;
  } {
    const tasks = Array.from(this.tasks.values());
    const byStatus = {} as Record<TaskStatus, number>;

    for (const task of tasks) {
      byStatus[task.status] = (byStatus[task.status] || 0) + 1;
    }

    const blockedTasks = tasks.filter(t => t.status === 'blocked');
    const completionRate = tasks.length > 0
      ? (byStatus['done'] || 0) / tasks.length * 100
      : 0;

    return {
      total: tasks.length,
      byStatus,
      blockedTasks,
      completionRate
    };
  }
}

export const taskManager = new TaskManager();
```

## 출력 형식

```
📋 Taskmaster 프로젝트 현황

프로젝트: E-commerce Platform
PRD 섹션: 5개 분석됨

생성된 태스크:
├── 총: 47개
├── 상태별:
│   ├── ✅ 완료: 12개 (25.5%)
│   ├── 🔄 진행 중: 3개
│   ├── 📋 대기: 28개
│   └── ⛔ 블로킹: 4개
└── 우선순위별:
    ├── 🔴 Critical: 5개
    ├── 🟠 High: 12개
    ├── 🟡 Medium: 20개
    └── 🟢 Low: 10개

다음 추천 태스크:
┌────────────────────────────────────────┐
│ #15: 사용자 인증 API 구현              │
│ Priority: Critical | Complexity: Moderate │
│ 의존성: #12 DB 스키마 ✅               │
│ Acceptance Criteria:                   │
│ - JWT 토큰 발급                        │
│ - 리프레시 토큰 구현                   │
│ - 비밀번호 해싱                        │
└────────────────────────────────────────┘

의존성 그래프:
\`\`\`
#1 [DB 설계] ──→ #5 [API 설계] ──→ #15 [인증 API]
                     │
                     └──→ #16 [상품 API]
\`\`\`

블로킹 이슈:
⚠️ #22: 외부 결제 API 연동 대기 중
   → 담당자: 결제팀 API 키 발급 필요
```

## 관련 명령어

- `/mcp-sequential-thinking` - 순차적 사고
- `/workflow-agile` - 애자일 워크플로우
- `/project-health` - 프로젝트 건강
