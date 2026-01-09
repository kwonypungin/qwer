---
name: mcp-sequential-thinking
description: "Sequential Thinking MCP 통합. 복잡한 문제 단계별 분해, 사고 과정 추적, 논리적 추론 체인. Use for complex reasoning. Keywords: sequential-thinking, reasoning, step-by-step, logic, decomposition, chain-of-thought."
---

# Sequential Thinking MCP Integration

복잡한 문제를 단계별로 분해하고 논리적으로 해결합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: problem-decomposer
    trigger: 문제 분해 시
    role: 복잡한 문제를 하위 문제로 분해

  - name: step-validator
    trigger: 단계 검증 시
    role: 각 사고 단계의 논리적 타당성 검증

  - name: solution-synthesizer
    trigger: 솔루션 통합 시
    role: 분해된 해결책을 최종 솔루션으로 통합
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "sequential-thinking": {
      "command": "npx",
      "args": ["-y", "@anthropic/sequential-thinking-mcp"],
      "env": {}
    }
  }
}
```

## 사고 프레임워크

```typescript
// src/thinking/sequential.ts
interface ThinkingStep {
  id: string;
  thought: string;
  reasoning: string;
  confidence: number;
  dependencies: string[];
  outcome?: string;
}

interface ThinkingChain {
  problem: string;
  steps: ThinkingStep[];
  currentStep: number;
  totalSteps: number;
  canRevise: boolean;
  branches?: ThinkingBranch[];
}

interface ThinkingBranch {
  fromStep: string;
  reason: string;
  alternativeSteps: ThinkingStep[];
}

// Sequential Thinking 패턴
const thinkingPatterns = {
  // 1. 선형 분해 (Linear Decomposition)
  linear: {
    description: "문제를 순차적 단계로 분해",
    useCase: "명확한 순서가 있는 작업",
    example: "API 엔드포인트 구현: 스키마 → 라우트 → 컨트롤러 → 테스트"
  },

  // 2. 계층적 분해 (Hierarchical)
  hierarchical: {
    description: "큰 문제를 작은 하위 문제로 분해",
    useCase: "복잡한 시스템 설계",
    example: "인증 시스템: 로그인 / 회원가입 / 비밀번호 재설정 / 세션 관리"
  },

  // 3. 인과 추론 (Causal Reasoning)
  causal: {
    description: "원인과 결과 관계 추적",
    useCase: "버그 디버깅, 장애 분석",
    example: "메모리 누수 → GC 로그 분석 → 힙 덤프 → 객체 참조 추적"
  },

  // 4. 가설 검증 (Hypothesis Testing)
  hypothesis: {
    description: "가설 설정 후 검증",
    useCase: "성능 최적화, A/B 테스트",
    example: "N+1 쿼리가 원인? → 쿼리 로깅 → 실행 계획 분석 → 검증"
  }
};
```

## 문제 해결 워크플로우

```typescript
// src/thinking/workflow.ts
class SequentialThinkingWorkflow {
  private chain: ThinkingChain;

  constructor(problem: string) {
    this.chain = {
      problem,
      steps: [],
      currentStep: 0,
      totalSteps: 0,
      canRevise: true
    };
  }

  // 1단계: 문제 분석
  analyzeProblem(): ThinkingStep {
    return {
      id: 'analyze',
      thought: '문제의 핵심 요소를 파악합니다',
      reasoning: `
        - 무엇이 문제인가?
        - 현재 상태는?
        - 목표 상태는?
        - 제약 조건은?
      `,
      confidence: 0,
      dependencies: []
    };
  }

  // 2단계: 분해
  decompose(analysis: ThinkingStep): ThinkingStep[] {
    return [
      {
        id: 'decompose-1',
        thought: '문제를 하위 문제로 분해',
        reasoning: '복잡한 문제를 관리 가능한 단위로 분리',
        confidence: 0,
        dependencies: [analysis.id]
      }
    ];
  }

  // 3단계: 각 하위 문제 해결
  solveSubProblem(subProblem: ThinkingStep): ThinkingStep {
    return {
      id: `solve-${subProblem.id}`,
      thought: `하위 문제 해결: ${subProblem.thought}`,
      reasoning: '단계별 접근으로 해결',
      confidence: 0,
      dependencies: [subProblem.id]
    };
  }

  // 4단계: 검증
  validate(solution: ThinkingStep): ThinkingStep {
    return {
      id: `validate-${solution.id}`,
      thought: '해결책 검증',
      reasoning: `
        - 요구사항 충족 여부
        - 엣지 케이스 처리
        - 성능 영향
      `,
      confidence: 0,
      dependencies: [solution.id]
    };
  }

  // 5단계: 수정 (필요시)
  revise(validation: ThinkingStep): ThinkingStep | null {
    if (!this.chain.canRevise) return null;

    return {
      id: `revise-${validation.id}`,
      thought: '검증 결과에 따른 수정',
      reasoning: '발견된 문제점 보완',
      confidence: 0,
      dependencies: [validation.id]
    };
  }

  // 전체 실행
  async execute(): Promise<ThinkingChain> {
    const analysis = this.analyzeProblem();
    this.chain.steps.push(analysis);

    const subProblems = this.decompose(analysis);
    this.chain.steps.push(...subProblems);

    for (const subProblem of subProblems) {
      const solution = this.solveSubProblem(subProblem);
      this.chain.steps.push(solution);

      const validation = this.validate(solution);
      this.chain.steps.push(validation);

      const revision = this.revise(validation);
      if (revision) {
        this.chain.steps.push(revision);
      }
    }

    this.chain.totalSteps = this.chain.steps.length;
    return this.chain;
  }
}
```

## 사고 추적 시각화

```typescript
// src/thinking/visualizer.ts
function visualizeThinkingChain(chain: ThinkingChain): string {
  const lines: string[] = [];

  lines.push(`🧠 Sequential Thinking: ${chain.problem}`);
  lines.push('');

  for (let i = 0; i < chain.steps.length; i++) {
    const step = chain.steps[i];
    const isCurrentStep = i === chain.currentStep;
    const prefix = isCurrentStep ? '▶' : '○';
    const indent = '  '.repeat(step.dependencies.length);

    lines.push(`${indent}${prefix} Step ${i + 1}: ${step.thought}`);

    if (step.reasoning) {
      const reasoningLines = step.reasoning.trim().split('\n');
      for (const line of reasoningLines) {
        lines.push(`${indent}  │ ${line.trim()}`);
      }
    }

    if (step.outcome) {
      lines.push(`${indent}  └─ Result: ${step.outcome}`);
    }

    lines.push('');
  }

  lines.push(`Progress: ${chain.currentStep}/${chain.totalSteps}`);

  return lines.join('\n');
}
```

## 분기 처리

```typescript
// 사고 과정에서 분기가 필요한 경우
interface ThinkingBranch {
  condition: string;
  branches: {
    name: string;
    steps: ThinkingStep[];
    probability: number;
  }[];
}

function handleBranching(
  currentStep: ThinkingStep,
  alternatives: string[]
): ThinkingBranch {
  return {
    condition: currentStep.thought,
    branches: alternatives.map((alt, idx) => ({
      name: alt,
      steps: [],
      probability: 1 / alternatives.length
    }))
  };
}

// 예시: 버그 원인 분석 시 분기
const debuggingBranch: ThinkingBranch = {
  condition: "API 응답 지연 원인 분석",
  branches: [
    {
      name: "데이터베이스 쿼리 지연",
      steps: [
        { id: 'db-1', thought: 'Slow query 로그 확인', reasoning: '', confidence: 0.7, dependencies: [] },
        { id: 'db-2', thought: '실행 계획 분석', reasoning: '', confidence: 0, dependencies: ['db-1'] }
      ],
      probability: 0.5
    },
    {
      name: "네트워크 지연",
      steps: [
        { id: 'net-1', thought: '네트워크 레이턴시 측정', reasoning: '', confidence: 0.3, dependencies: [] }
      ],
      probability: 0.3
    },
    {
      name: "애플리케이션 로직",
      steps: [
        { id: 'app-1', thought: '프로파일링 실행', reasoning: '', confidence: 0.2, dependencies: [] }
      ],
      probability: 0.2
    }
  ]
};
```

## 출력 형식

```
🧠 Sequential Thinking 분석

문제: "대규모 데이터 마이그레이션 전략 수립"

사고 과정:
┌────────────────────────────────────────────────┐
│ Step 1: 문제 분석                              │
│ ├─ 현재: 레거시 MySQL (500GB)                 │
│ ├─ 목표: PostgreSQL + 새 스키마               │
│ └─ 제약: 다운타임 최소화 필요                 │
├────────────────────────────────────────────────┤
│ Step 2: 문제 분해                              │
│ ├─ 2.1 스키마 매핑 전략                       │
│ ├─ 2.2 데이터 변환 로직                       │
│ ├─ 2.3 점진적 마이그레이션 방법               │
│ └─ 2.4 검증 및 롤백 계획                      │
├────────────────────────────────────────────────┤
│ Step 3: 해결책 도출                            │
│ ├─ Dual-write 패턴 적용                       │
│ ├─ CDC(Change Data Capture) 활용              │
│ └─ Shadow 테이블로 점진적 전환                │
├────────────────────────────────────────────────┤
│ Step 4: 검증                                   │
│ ├─ 데이터 정합성 체크 쿼리                    │
│ ├─ 성능 벤치마크                              │
│ └─ 롤백 테스트                                │
└────────────────────────────────────────────────┘

결론:
✅ CDC + Dual-write 조합으로 무중단 마이그레이션 가능
✅ 예상 소요 시간: 3-4주 (점진적)
⚠️ 주의: 외래키 제약 순서 고려 필요

다음 단계:
1. 상세 마이그레이션 스크립트 작성
2. 테스트 환경에서 리허설
3. 모니터링 대시보드 구축
```

## 관련 명령어

- `/mcp-context7` - 문서 조회
- `/thinking-tree` - 트리 사고
- `/thinking-react` - ReAct 패턴
