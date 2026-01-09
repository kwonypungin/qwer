---
name: test-visual
description: "시각적 회귀 테스트. 스크린샷 비교, UI 변경 감지, 크로스 브라우저 검증. Use for visual regression testing, screenshot comparison. Keywords: visual, screenshot, regression, percy, chromatic, backstop."
---

# Visual Regression Test

시각적 회귀 테스트로 UI 변경을 감지합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: visual-capture
    trigger: 스크린샷 캡처 시
    role: 브라우저/뷰포트별 스크린샷 캡처

  - name: visual-diff
    trigger: 비교 분석 시
    role: 베이스라인과 현재 스크린샷 비교

  - name: visual-reviewer
    trigger: 변경 검토 시
    role: 의도적 변경과 회귀 구분
```

## Playwright Visual Testing

### 기본 설정

```typescript
// playwright.config.ts
import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './visual-tests',
  snapshotDir: './__snapshots__',
  snapshotPathTemplate: '{testDir}/__screenshots__/{testFilePath}/{arg}{ext}',
  expect: {
    toHaveScreenshot: {
      maxDiffPixels: 100,
      threshold: 0.2,
      animations: 'disabled',
    },
  },
  use: {
    screenshot: 'only-on-failure',
  },
  projects: [
    {
      name: 'Desktop Chrome',
      use: {
        viewport: { width: 1280, height: 720 },
        browserName: 'chromium',
      },
    },
    {
      name: 'Desktop Firefox',
      use: {
        viewport: { width: 1280, height: 720 },
        browserName: 'firefox',
      },
    },
    {
      name: 'Mobile Safari',
      use: {
        ...devices['iPhone 13'],
      },
    },
  ],
});
```

### 컴포넌트 시각적 테스트

```typescript
// visual-tests/components/button.spec.ts
import { test, expect } from '@playwright/test';

test.describe('Button Visual Tests', () => {
  test.beforeEach(async ({ page }) => {
    await page.goto('/storybook?id=components-button--default');
  });

  test('primary button', async ({ page }) => {
    const button = page.locator('[data-testid="button-primary"]');
    await expect(button).toHaveScreenshot('button-primary.png');
  });

  test('button states', async ({ page }) => {
    // Default
    await expect(page.locator('.btn-primary')).toHaveScreenshot('btn-default.png');

    // Hover
    await page.locator('.btn-primary').hover();
    await expect(page.locator('.btn-primary')).toHaveScreenshot('btn-hover.png');

    // Active
    await page.locator('.btn-primary').click({ force: true });
    await expect(page.locator('.btn-primary')).toHaveScreenshot('btn-active.png');

    // Disabled
    await page.goto('/storybook?id=components-button--disabled');
    await expect(page.locator('.btn-disabled')).toHaveScreenshot('btn-disabled.png');
  });
});
```

### 페이지 시각적 테스트

```typescript
// visual-tests/pages/dashboard.spec.ts
import { test, expect } from '@playwright/test';

test.describe('Dashboard Visual Tests', () => {
  test.beforeEach(async ({ page }) => {
    // 로그인 상태 설정
    await page.goto('/login');
    await page.fill('[name="email"]', 'test@example.com');
    await page.fill('[name="password"]', 'password');
    await page.click('button[type="submit"]');
    await page.waitForURL('/dashboard');
  });

  test('full page screenshot', async ({ page }) => {
    // 동적 컨텐츠 숨기기
    await page.evaluate(() => {
      document.querySelectorAll('[data-dynamic]').forEach(el => {
        el.style.visibility = 'hidden';
      });
    });

    await expect(page).toHaveScreenshot('dashboard-full.png', {
      fullPage: true,
    });
  });

  test('sidebar collapsed', async ({ page }) => {
    await page.click('[data-testid="sidebar-toggle"]');
    await expect(page.locator('.sidebar')).toHaveScreenshot('sidebar-collapsed.png');
  });

  test('responsive breakpoints', async ({ page }) => {
    const breakpoints = [
      { name: 'mobile', width: 375 },
      { name: 'tablet', width: 768 },
      { name: 'desktop', width: 1280 },
      { name: 'wide', width: 1920 },
    ];

    for (const bp of breakpoints) {
      await page.setViewportSize({ width: bp.width, height: 800 });
      await expect(page).toHaveScreenshot(`dashboard-${bp.name}.png`);
    }
  });
});
```

## Storybook + Chromatic

```typescript
// .storybook/main.ts
export default {
  stories: ['../src/**/*.stories.@(js|jsx|ts|tsx)'],
  addons: ['@chromatic-com/storybook'],
};

// Button.stories.tsx
import type { Meta, StoryObj } from '@storybook/react';
import { Button } from './Button';

const meta: Meta<typeof Button> = {
  component: Button,
  parameters: {
    chromatic: {
      viewports: [375, 768, 1280],
      delay: 300,
    },
  },
};

export default meta;
type Story = StoryObj<typeof Button>;

export const Primary: Story = {
  args: {
    variant: 'primary',
    children: 'Primary Button',
  },
};

export const AllVariants: Story = {
  render: () => (
    <div style={{ display: 'flex', gap: '8px' }}>
      <Button variant="primary">Primary</Button>
      <Button variant="secondary">Secondary</Button>
      <Button variant="outline">Outline</Button>
      <Button variant="ghost">Ghost</Button>
    </div>
  ),
  parameters: {
    chromatic: { disableSnapshot: false },
  },
};
```

## 동적 컨텐츠 처리

```typescript
// visual-tests/utils/stabilize.ts
export async function stabilizePage(page: Page) {
  // 애니메이션 비활성화
  await page.addStyleTag({
    content: `
      *, *::before, *::after {
        animation-duration: 0s !important;
        transition-duration: 0s !important;
      }
    `,
  });

  // 이미지 로딩 대기
  await page.waitForFunction(() => {
    const images = document.querySelectorAll('img');
    return Array.from(images).every(img => img.complete);
  });

  // 폰트 로딩 대기
  await page.evaluate(() => document.fonts.ready);

  // 네트워크 안정화
  await page.waitForLoadState('networkidle');
}

// 사용
test('stable screenshot', async ({ page }) => {
  await page.goto('/dashboard');
  await stabilizePage(page);
  await expect(page).toHaveScreenshot();
});
```

## 비교 결과 분석

```yaml
visualDiffResults:
  summary:
    total: 45
    passed: 42
    failed: 3
    new: 0

  diffs:
    - screenshot: dashboard-full.png
      diffPixels: 1250
      diffPercentage: 0.8%
      status: failed
      reason: "Header 높이 변경"

    - screenshot: button-hover.png
      diffPixels: 450
      diffPercentage: 2.1%
      status: failed
      reason: "호버 색상 변경"

    - screenshot: sidebar-collapsed.png
      diffPixels: 80
      diffPercentage: 0.1%
      status: passed
      reason: "허용 범위 내 차이"
```

## 출력 형식

```
🖼️ 시각적 회귀 테스트 완료

브라우저: Chrome, Firefox, Safari
뷰포트: Desktop (1280), Tablet (768), Mobile (375)

테스트 결과:
✅ 42 passed
❌ 3 failed
🆕 0 new baselines

실패한 테스트:
1. dashboard-full.png
   차이: 1,250px (0.8%)
   원인: Header 높이 5px 증가

2. button-hover.png
   차이: 450px (2.1%)
   원인: 호버 배경색 변경 (#3b82f6 → #2563eb)

3. card-component.png
   차이: 320px (1.5%)
   원인: 그림자 값 변경

검토 필요:
1. Header 높이 변경이 의도적인가?
2. 버튼 호버 색상 변경이 디자인 시스템과 일치하는가?

베이스라인 업데이트:
npx playwright test --update-snapshots

생성된 파일:
- visual-report/index.html
- __screenshots__/diff/*.png
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.css",
        "command": "npx playwright test visual-tests/"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-snapshot` - 스냅샷 테스트
- `/test-accessibility` - 접근성 테스트
- `/test-e2e` - E2E 테스트
