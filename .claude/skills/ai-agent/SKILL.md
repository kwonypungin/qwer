---
name: ai-agent
description: "AI 에이전트 개발. LLM 기반 에이전트, 도구 사용, 멀티 에이전트 시스템. Use for AI agent development. Keywords: agent, llm, tool-use, langgraph, crew, autogen."
---

# AI Agent Development

LLM 기반 AI 에이전트를 개발합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: agent-architect
    trigger: 에이전트 설계 시
    role: 에이전트 아키텍처 및 도구 설계

  - name: tool-builder
    trigger: 도구 생성 시
    role: 에이전트용 도구 함수 구현

  - name: orchestrator
    trigger: 멀티 에이전트 시
    role: 에이전트 간 협업 조율
```

## 기본 에이전트 구조

```typescript
// src/agents/base-agent.ts
interface Tool {
  name: string;
  description: string;
  parameters: Record<string, any>;
  execute: (params: any) => Promise<any>;
}

interface Message {
  role: 'system' | 'user' | 'assistant' | 'tool';
  content: string;
  toolCallId?: string;
}

interface AgentConfig {
  name: string;
  systemPrompt: string;
  tools: Tool[];
  maxIterations?: number;
  temperature?: number;
}

export class Agent {
  private config: AgentConfig;
  private messages: Message[] = [];
  private llm: LLMClient;

  constructor(config: AgentConfig) {
    this.config = config;
    this.llm = new LLMClient();
    this.messages.push({
      role: 'system',
      content: config.systemPrompt,
    });
  }

  async run(input: string): Promise<string> {
    this.messages.push({ role: 'user', content: input });

    for (let i = 0; i < (this.config.maxIterations || 10); i++) {
      const response = await this.llm.chat({
        messages: this.messages,
        tools: this.config.tools.map((t) => ({
          type: 'function',
          function: {
            name: t.name,
            description: t.description,
            parameters: t.parameters,
          },
        })),
        temperature: this.config.temperature || 0,
      });

      // 도구 호출 처리
      if (response.toolCalls && response.toolCalls.length > 0) {
        this.messages.push({
          role: 'assistant',
          content: response.content || '',
        });

        for (const toolCall of response.toolCalls) {
          const tool = this.config.tools.find(
            (t) => t.name === toolCall.function.name
          );

          if (tool) {
            const result = await tool.execute(
              JSON.parse(toolCall.function.arguments)
            );

            this.messages.push({
              role: 'tool',
              content: JSON.stringify(result),
              toolCallId: toolCall.id,
            });
          }
        }
      } else {
        // 최종 응답
        return response.content || '';
      }
    }

    return 'Max iterations reached';
  }
}
```

## 도구 정의

```typescript
// src/agents/tools/index.ts
import { Tool } from '../base-agent';

export const searchTool: Tool = {
  name: 'web_search',
  description: 'Search the web for information',
  parameters: {
    type: 'object',
    properties: {
      query: { type: 'string', description: 'Search query' },
      numResults: { type: 'number', description: 'Number of results' },
    },
    required: ['query'],
  },
  execute: async ({ query, numResults = 5 }) => {
    // 웹 검색 API 호출
    const results = await searchAPI(query, numResults);
    return results;
  },
};

export const calculatorTool: Tool = {
  name: 'calculator',
  description: 'Perform mathematical calculations',
  parameters: {
    type: 'object',
    properties: {
      expression: { type: 'string', description: 'Math expression to evaluate' },
    },
    required: ['expression'],
  },
  execute: async ({ expression }) => {
    // 안전한 수식 계산
    const result = evaluateMathExpression(expression);
    return { result };
  },
};

export const codeExecutorTool: Tool = {
  name: 'execute_code',
  description: 'Execute Python code in a sandboxed environment',
  parameters: {
    type: 'object',
    properties: {
      code: { type: 'string', description: 'Python code to execute' },
    },
    required: ['code'],
  },
  execute: async ({ code }) => {
    // 샌드박스 코드 실행
    const output = await sandboxExecute(code);
    return output;
  },
};

export const fileReadTool: Tool = {
  name: 'read_file',
  description: 'Read contents of a file',
  parameters: {
    type: 'object',
    properties: {
      path: { type: 'string', description: 'File path' },
    },
    required: ['path'],
  },
  execute: async ({ path }) => {
    const content = await fs.readFile(path, 'utf-8');
    return { content };
  },
};
```

## ReAct 에이전트

```typescript
// src/agents/react-agent.ts
import { Agent } from './base-agent';

export class ReActAgent extends Agent {
  private thoughtHistory: string[] = [];

  async run(input: string): Promise<string> {
    const prompt = `
You are a helpful assistant that uses tools to answer questions.
Use the ReAct (Reason + Act) framework:

1. Thought: Think about what you need to do
2. Action: Choose a tool to use
3. Observation: See the result
4. Repeat until you have the answer

Question: ${input}

Begin!
`;

    return super.run(prompt);
  }

  // 사고 과정 추적
  getThoughtHistory(): string[] {
    return this.thoughtHistory;
  }
}

// 사용 예시
const agent = new ReActAgent({
  name: 'research-agent',
  systemPrompt: 'You are a research assistant.',
  tools: [searchTool, calculatorTool],
});

const result = await agent.run('What is the population of Japan multiplied by 2?');
```

## 멀티 에이전트 시스템

```typescript
// src/agents/multi-agent.ts
interface AgentRole {
  agent: Agent;
  role: string;
  responsibilities: string[];
}

export class MultiAgentOrchestrator {
  private agents: Map<string, AgentRole> = new Map();
  private conversationHistory: Message[] = [];

  registerAgent(name: string, role: AgentRole): void {
    this.agents.set(name, role);
  }

  async coordinate(task: string): Promise<string> {
    // 1. 작업 분해
    const subtasks = await this.decomposeTask(task);

    // 2. 에이전트 할당
    const assignments = await this.assignAgents(subtasks);

    // 3. 병렬/순차 실행
    const results: Map<string, string> = new Map();

    for (const assignment of assignments) {
      const { agentName, subtask, dependencies } = assignment;

      // 의존성 대기
      const depResults = dependencies.map((d) => results.get(d) || '');

      const agent = this.agents.get(agentName);
      if (agent) {
        const context = depResults.join('\n');
        const result = await agent.agent.run(`${subtask}\n\nContext:\n${context}`);
        results.set(subtask, result);
      }
    }

    // 4. 결과 종합
    return this.synthesizeResults(results);
  }

  private async decomposeTask(task: string): Promise<string[]> {
    // LLM을 사용해 작업 분해
    return [];
  }

  private async assignAgents(subtasks: string[]): Promise<any[]> {
    // 적절한 에이전트 할당
    return [];
  }

  private async synthesizeResults(results: Map<string, string>): Promise<string> {
    // 결과 종합
    return Array.from(results.values()).join('\n\n');
  }
}

// 팀 구성 예시
const orchestrator = new MultiAgentOrchestrator();

orchestrator.registerAgent('researcher', {
  agent: new Agent({ /* ... */ }),
  role: 'Research Specialist',
  responsibilities: ['Gather information', 'Verify facts'],
});

orchestrator.registerAgent('analyst', {
  agent: new Agent({ /* ... */ }),
  role: 'Data Analyst',
  responsibilities: ['Analyze data', 'Generate insights'],
});

orchestrator.registerAgent('writer', {
  agent: new Agent({ /* ... */ }),
  role: 'Content Writer',
  responsibilities: ['Write reports', 'Summarize findings'],
});
```

## 출력 형식

```
🤖 AI 에이전트 설정 완료

에이전트: research-agent

도구:
├── web_search - 웹 검색
├── calculator - 수학 계산
├── execute_code - 코드 실행
└── read_file - 파일 읽기

프레임워크: ReAct
최대 반복: 10회
온도: 0.0

멀티 에이전트 구성:
├── researcher (정보 수집)
├── analyst (데이터 분석)
└── writer (보고서 작성)

실행 예시:
const result = await agent.run('Analyze market trends');

사고 과정:
1. Thought: 시장 데이터를 검색해야 함
2. Action: web_search("market trends 2024")
3. Observation: [검색 결과]
4. Thought: 데이터를 분석해야 함
5. Final Answer: ...
```

## 관련 명령어

- `/ai-prompt` - 프롬프트 엔지니어링
- `/util-cli` - CLI 도구 개발
- `/api-client-gen` - API 클라이언트 생성
