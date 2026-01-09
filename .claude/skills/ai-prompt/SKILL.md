---
name: ai-prompt
description: "AI 프롬프트 엔지니어링. 효과적인 프롬프트 작성, 템플릿 관리, Few-shot 학습, Chain-of-Thought. Use for prompt engineering. Keywords: prompt, llm, gpt, claude, few-shot, cot."
---

# AI Prompt Engineering

효과적인 AI 프롬프트를 설계하고 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: prompt-designer
    trigger: 프롬프트 설계 시
    role: 효과적인 프롬프트 구조 설계

  - name: template-manager
    trigger: 템플릿 관리 시
    role: 재사용 가능한 프롬프트 템플릿 관리

  - name: evaluator
    trigger: 프롬프트 평가 시
    role: 프롬프트 품질 및 효과성 평가
```

## 프롬프트 템플릿 시스템

```typescript
// src/prompts/template.ts
interface PromptTemplate {
  name: string;
  description: string;
  template: string;
  variables: string[];
  examples?: Example[];
  systemPrompt?: string;
}

interface Example {
  input: Record<string, string>;
  output: string;
}

export class PromptManager {
  private templates: Map<string, PromptTemplate> = new Map();

  register(template: PromptTemplate): void {
    this.templates.set(template.name, template);
  }

  render(name: string, variables: Record<string, string>): string {
    const template = this.templates.get(name);
    if (!template) throw new Error(`Template not found: ${name}`);

    let result = template.template;

    // 변수 치환
    for (const [key, value] of Object.entries(variables)) {
      result = result.replace(new RegExp(`{{${key}}}`, 'g'), value);
    }

    // Few-shot 예제 추가
    if (template.examples && template.examples.length > 0) {
      const examplesText = template.examples
        .map((ex) => {
          const inputText = Object.entries(ex.input)
            .map(([k, v]) => `${k}: ${v}`)
            .join('\n');
          return `Input:\n${inputText}\n\nOutput:\n${ex.output}`;
        })
        .join('\n\n---\n\n');

      result = `Examples:\n${examplesText}\n\n---\n\nNow process this:\n${result}`;
    }

    return result;
  }

  getSystemPrompt(name: string): string | undefined {
    return this.templates.get(name)?.systemPrompt;
  }
}

// 프롬프트 매니저 인스턴스
export const promptManager = new PromptManager();
```

## 프롬프트 패턴

```typescript
// src/prompts/patterns.ts

// 1. Zero-shot 프롬프트
export const zeroShotPrompt = {
  name: 'zero-shot-classify',
  template: `Classify the following text into one of these categories: {{categories}}

Text: {{text}}

Category:`,
};

// 2. Few-shot 프롬프트
export const fewShotPrompt = {
  name: 'few-shot-sentiment',
  template: `Analyze the sentiment of the following text.

Text: {{text}}

Sentiment:`,
  examples: [
    { input: { text: '이 제품 정말 좋아요!' }, output: 'positive' },
    { input: { text: '별로예요. 실망했습니다.' }, output: 'negative' },
    { input: { text: '그냥 그래요.' }, output: 'neutral' },
  ],
};

// 3. Chain-of-Thought (CoT)
export const cotPrompt = {
  name: 'cot-reasoning',
  template: `Solve the following problem step by step.

Problem: {{problem}}

Let's think step by step:
1.`,
  systemPrompt: 'You are a logical reasoning assistant. Break down complex problems into clear steps.',
};

// 4. Self-Consistency
export const selfConsistencyPrompt = {
  name: 'self-consistency',
  template: `Answer the following question. Provide 3 different reasoning paths, then synthesize the final answer.

Question: {{question}}

Reasoning Path 1:

Reasoning Path 2:

Reasoning Path 3:

Final Answer (based on majority/synthesis):`,
};

// 5. ReAct (Reasoning + Acting)
export const reactPrompt = {
  name: 'react-agent',
  template: `You have access to the following tools: {{tools}}

Question: {{question}}

Use the following format:
Thought: [your reasoning about what to do]
Action: [tool name]
Action Input: [input to the tool]
Observation: [result of the action]
... (repeat as needed)
Thought: I now know the final answer
Final Answer: [your answer]

Begin!

Thought:`,
};

// 6. Tree-of-Thoughts
export const totPrompt = {
  name: 'tree-of-thoughts',
  template: `Solve the following problem by exploring multiple solution paths.

Problem: {{problem}}

For each step:
1. Generate 3 possible approaches
2. Evaluate each approach
3. Select the most promising one
4. Continue until solution is found

Step 1 - Generate approaches:
Approach A:
Approach B:
Approach C:

Evaluation:`,
};
```

## 프롬프트 최적화

```typescript
// src/prompts/optimizer.ts
interface PromptEvaluation {
  accuracy: number;
  consistency: number;
  latency: number;
  tokenUsage: number;
}

interface OptimizationResult {
  originalPrompt: string;
  optimizedPrompt: string;
  improvement: number;
  suggestions: string[];
}

export class PromptOptimizer {
  // 프롬프트 압축 (토큰 절약)
  compress(prompt: string): string {
    return prompt
      .replace(/\s+/g, ' ')           // 중복 공백 제거
      .replace(/^\s+|\s+$/gm, '')     // 줄 시작/끝 공백 제거
      .replace(/\n{3,}/g, '\n\n');    // 중복 줄바꿈 제거
  }

  // 명확성 개선
  clarify(prompt: string): string {
    const improvements: string[] = [];

    // 모호한 표현 감지
    const vagueTerms = ['it', 'this', 'that', 'thing', 'stuff'];
    for (const term of vagueTerms) {
      if (new RegExp(`\\b${term}\\b`, 'i').test(prompt)) {
        improvements.push(`Consider replacing "${term}" with a specific noun`);
      }
    }

    // 이중 부정 감지
    if (/not\s+\w*n't|n't\s+not/i.test(prompt)) {
      improvements.push('Avoid double negatives');
    }

    return prompt; // 개선 제안과 함께 반환
  }

  // 구조화 개선
  structure(prompt: string): string {
    // XML 태그로 구조화
    const sections = prompt.split('\n\n');
    if (sections.length > 1) {
      return sections
        .map((section, i) => {
          if (section.startsWith('Example')) {
            return `<examples>\n${section}\n</examples>`;
          }
          if (i === 0) {
            return `<instructions>\n${section}\n</instructions>`;
          }
          return `<context>\n${section}\n</context>`;
        })
        .join('\n\n');
    }
    return prompt;
  }

  // A/B 테스트
  async abTest(
    prompts: string[],
    testCases: Array<{ input: Record<string, string>; expected: string }>,
    runFn: (prompt: string, input: Record<string, string>) => Promise<string>
  ): Promise<{ winner: number; scores: number[] }> {
    const scores = await Promise.all(
      prompts.map(async (prompt) => {
        let correct = 0;
        for (const testCase of testCases) {
          const result = await runFn(prompt, testCase.input);
          if (result.toLowerCase().includes(testCase.expected.toLowerCase())) {
            correct++;
          }
        }
        return correct / testCases.length;
      })
    );

    const winner = scores.indexOf(Math.max(...scores));
    return { winner, scores };
  }
}
```

## 시스템 프롬프트 라이브러리

```typescript
// src/prompts/system-prompts.ts
export const systemPrompts = {
  codeReviewer: `You are an expert code reviewer. Your role is to:
- Identify bugs, security vulnerabilities, and performance issues
- Suggest improvements following best practices
- Be constructive and educational in your feedback
- Prioritize issues by severity (critical, major, minor)`,

  technicalWriter: `You are a technical documentation specialist. Your role is to:
- Write clear, concise documentation
- Use consistent terminology
- Include relevant code examples
- Structure content for easy navigation`,

  dataAnalyst: `You are a data analysis expert. Your role is to:
- Interpret data accurately
- Identify patterns and anomalies
- Provide actionable insights
- Explain statistical concepts clearly`,

  debugger: `You are a debugging assistant. Your role is to:
- Analyze error messages and stack traces
- Identify root causes of issues
- Suggest step-by-step debugging approaches
- Recommend fixes with explanations`,
};
```

## 출력 형식

```
🤖 프롬프트 엔지니어링 도구

등록된 템플릿:
├── zero-shot-classify
├── few-shot-sentiment
├── cot-reasoning
├── react-agent
└── tree-of-thoughts

시스템 프롬프트:
├── codeReviewer
├── technicalWriter
├── dataAnalyst
└── debugger

최적화 기능:
✅ 토큰 압축
✅ 명확성 개선
✅ 구조화 (XML 태그)
✅ A/B 테스트

사용 예시:
const prompt = promptManager.render('cot-reasoning', {
  problem: 'Calculate compound interest...'
});
```

## 관련 명령어

- `/code-analyzer` - 코드 분석
- `/doc-api` - API 문서화
- `/util-cli` - CLI 도구 개발
