---
name: mcp-browser
description: "Browser MCP 통합. 브라우저 자동화, 페이지 상호작용, 스크린샷, 폼 입력, 클릭 이벤트. Use for browser automation. Keywords: browser, automation, playwright, puppeteer, click, screenshot."
---

# Browser MCP Integration

브라우저를 자동화하여 웹 페이지와 상호작용합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: page-navigator
    trigger: 페이지 탐색 시
    role: URL 이동 및 페이지 로딩 관리

  - name: element-interactor
    trigger: 요소 상호작용 시
    role: 클릭, 입력, 스크롤 등 수행

  - name: state-observer
    trigger: 상태 관찰 시
    role: 페이지 상태 모니터링 및 대기
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "browser": {
      "command": "npx",
      "args": ["-y", "@anthropic/browser-mcp"],
      "env": {
        "BROWSER_TYPE": "chromium",
        "HEADLESS": "true"
      }
    }
  }
}
```

## 브라우저 액션

```typescript
// src/browser/actions.ts
interface BrowserAction {
  type: ActionType;
  selector?: string;
  value?: string;
  coordinate?: [number, number];
  options?: ActionOptions;
}

type ActionType =
  | 'navigate'
  | 'click'
  | 'type'
  | 'scroll'
  | 'screenshot'
  | 'wait'
  | 'hover'
  | 'select'
  | 'press'
  | 'evaluate';

interface ActionOptions {
  timeout?: number;
  waitUntil?: 'load' | 'domcontentloaded' | 'networkidle';
  delay?: number;
  button?: 'left' | 'right' | 'middle';
  clickCount?: number;
}

// MCP 도구 매핑
const browserTools = {
  // 네비게이션
  navigate: (url: string) => ({
    tool: 'browser_navigate',
    args: { url }
  }),

  // 스크린샷
  screenshot: () => ({
    tool: 'browser_screenshot',
    args: {}
  }),

  // 클릭
  click: (selector: string) => ({
    tool: 'browser_click',
    args: { selector }
  }),

  // 좌표 클릭
  clickCoordinate: (x: number, y: number) => ({
    tool: 'browser_click',
    args: { coordinate: [x, y] }
  }),

  // 텍스트 입력
  type: (selector: string, text: string) => ({
    tool: 'browser_type',
    args: { selector, text }
  }),

  // 스크롤
  scroll: (direction: 'up' | 'down', amount?: number) => ({
    tool: 'browser_scroll',
    args: { direction, amount }
  }),

  // 대기
  wait: (selector: string, timeout?: number) => ({
    tool: 'browser_wait',
    args: { selector, timeout }
  }),

  // JavaScript 실행
  evaluate: (script: string) => ({
    tool: 'browser_evaluate',
    args: { script }
  }),

  // 페이지 콘텐츠 읽기
  getContent: () => ({
    tool: 'browser_get_content',
    args: {}
  })
};
```

## 페이지 분석

```typescript
// src/browser/analyzer.ts
interface PageAnalysis {
  title: string;
  url: string;
  viewport: { width: number; height: number };
  interactiveElements: InteractiveElement[];
  forms: FormAnalysis[];
  accessibility: AccessibilityInfo;
}

interface InteractiveElement {
  type: 'button' | 'link' | 'input' | 'select' | 'checkbox' | 'radio';
  selector: string;
  text?: string;
  visible: boolean;
  enabled: boolean;
  coordinates: { x: number; y: number };
}

interface FormAnalysis {
  action?: string;
  method: string;
  fields: FormField[];
}

interface FormField {
  name: string;
  type: string;
  label?: string;
  required: boolean;
  selector: string;
}

// 페이지 분석 함수
async function analyzePage(): Promise<PageAnalysis> {
  // MCP browser_evaluate 호출
  const script = `
    (() => {
      const buttons = [...document.querySelectorAll('button, [role="button"]')];
      const links = [...document.querySelectorAll('a[href]')];
      const inputs = [...document.querySelectorAll('input, textarea, select')];

      return {
        title: document.title,
        url: window.location.href,
        viewport: {
          width: window.innerWidth,
          height: window.innerHeight
        },
        interactiveElements: [
          ...buttons.map(el => ({
            type: 'button',
            selector: getUniqueSelector(el),
            text: el.textContent?.trim(),
            visible: isVisible(el),
            enabled: !el.disabled,
            coordinates: el.getBoundingClientRect()
          })),
          ...links.map(el => ({
            type: 'link',
            selector: getUniqueSelector(el),
            text: el.textContent?.trim(),
            visible: isVisible(el),
            enabled: true,
            coordinates: el.getBoundingClientRect()
          }))
        ]
      };

      function isVisible(el) {
        const rect = el.getBoundingClientRect();
        return rect.width > 0 && rect.height > 0;
      }

      function getUniqueSelector(el) {
        if (el.id) return '#' + el.id;
        if (el.className) return el.tagName.toLowerCase() + '.' + el.className.split(' ').join('.');
        return el.tagName.toLowerCase();
      }
    })()
  `;

  return {} as PageAnalysis; // MCP 결과 반환
}
```

## 자동화 워크플로우

```typescript
// src/browser/workflows.ts

// 로그인 워크플로우
const loginWorkflow = {
  name: 'login',
  steps: [
    { action: 'navigate', url: '{{loginUrl}}' },
    { action: 'wait', selector: 'input[type="email"]' },
    { action: 'type', selector: 'input[type="email"]', value: '{{email}}' },
    { action: 'type', selector: 'input[type="password"]', value: '{{password}}' },
    { action: 'click', selector: 'button[type="submit"]' },
    { action: 'wait', selector: '.dashboard' },
    { action: 'screenshot' }
  ]
};

// 폼 제출 워크플로우
const formSubmitWorkflow = {
  name: 'form-submit',
  steps: [
    { action: 'navigate', url: '{{formUrl}}' },
    { action: 'wait', selector: 'form' },
    // 동적 필드 채우기
    { action: 'evaluate', script: 'fillFormFields({{formData}})' },
    { action: 'screenshot', name: 'before-submit' },
    { action: 'click', selector: 'button[type="submit"]' },
    { action: 'wait', timeout: 3000 },
    { action: 'screenshot', name: 'after-submit' }
  ]
};

// 데이터 수집 워크플로우
const scrapeWorkflow = {
  name: 'scrape-data',
  steps: [
    { action: 'navigate', url: '{{targetUrl}}' },
    { action: 'wait', selector: '{{contentSelector}}' },
    {
      action: 'evaluate',
      script: `
        const items = document.querySelectorAll('{{itemSelector}}');
        return Array.from(items).map(item => ({
          title: item.querySelector('{{titleSelector}}')?.textContent,
          link: item.querySelector('a')?.href
        }));
      `
    }
  ]
};

// 워크플로우 실행기
async function executeWorkflow(
  workflow: typeof loginWorkflow,
  variables: Record<string, string>
): Promise<any[]> {
  const results: any[] = [];

  for (const step of workflow.steps) {
    // 변수 치환
    const processedStep = JSON.parse(
      JSON.stringify(step).replace(/\{\{(\w+)\}\}/g, (_, key) => variables[key] || '')
    );

    // MCP 도구 호출
    // const result = await mcpCall('browser', processedStep.action, processedStep);
    // results.push(result);
  }

  return results;
}
```

## 시각적 검증

```typescript
// src/browser/visual.ts
interface VisualCheck {
  element: string;
  checks: VisualCheckType[];
}

type VisualCheckType =
  | { type: 'visible' }
  | { type: 'text'; contains: string }
  | { type: 'attribute'; name: string; value: string }
  | { type: 'style'; property: string; value: string }
  | { type: 'count'; min?: number; max?: number };

// 시각적 검증 실행
async function performVisualChecks(checks: VisualCheck[]): Promise<{
  passed: boolean;
  results: { check: VisualCheck; passed: boolean; message: string }[];
}> {
  const results = [];

  for (const check of checks) {
    for (const condition of check.checks) {
      // 각 조건에 대해 MCP evaluate 호출
      const script = generateCheckScript(check.element, condition);
      // const result = await mcpCall('browser', 'evaluate', { script });
    }
  }

  return {
    passed: results.every(r => r.passed),
    results
  };
}

function generateCheckScript(selector: string, check: VisualCheckType): string {
  switch (check.type) {
    case 'visible':
      return `!!document.querySelector('${selector}')`;
    case 'text':
      return `document.querySelector('${selector}')?.textContent?.includes('${check.contains}')`;
    case 'attribute':
      return `document.querySelector('${selector}')?.getAttribute('${check.name}') === '${check.value}'`;
    default:
      return 'true';
  }
}
```

## 출력 형식

```
🌐 Browser 자동화 실행 완료

세션 정보:
├── 브라우저: Chromium
├── 뷰포트: 1920x1080
├── 모드: Headless
└── 현재 URL: https://app.example.com/dashboard

실행된 액션:
1. ✅ navigate → https://app.example.com/login
2. ✅ type → email 입력
3. ✅ type → password 입력
4. ✅ click → 로그인 버튼
5. ✅ wait → 대시보드 로딩 완료
6. ✅ screenshot → login-success.png

페이지 분석:
┌─────────────────────────────────────┐
│ 인터랙티브 요소                     │
├─────────────────────────────────────┤
│ 버튼: 12개                          │
│ 링크: 45개                          │
│ 입력 필드: 8개                      │
│ 폼: 2개                             │
└─────────────────────────────────────┘

스크린샷:
📷 login-success.png (저장됨)

다음 가능한 액션:
- "프로필 설정" 버튼 클릭
- "새 프로젝트" 생성
- 네비게이션 메뉴 탐색
```

## 관련 명령어

- `/test-e2e` - E2E 테스트
- `/test-visual` - 시각적 테스트
- `/mcp-firecrawl` - 웹 크롤링
