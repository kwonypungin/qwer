---
name: test-accessibility
description: "접근성 테스트 및 감사. WCAG 준수 검증, axe-core, 스크린 리더 호환성. Use for accessibility testing, WCAG compliance, a11y audit. Keywords: accessibility, a11y, wcag, axe, aria, screen-reader."
---

# Accessibility Test

접근성 테스트로 WCAG 준수를 검증합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: a11y-scanner
    trigger: 접근성 스캔 시
    role: axe-core 기반 자동화 스캔

  - name: wcag-validator
    trigger: WCAG 검증 시
    role: WCAG 2.1 AA/AAA 준수 검증

  - name: a11y-reporter
    trigger: 리포트 생성 시
    role: 접근성 리포트 및 개선 가이드 생성
```

## Playwright + axe-core

### 설정

```typescript
// playwright.config.ts
import { defineConfig } from '@playwright/test';

export default defineConfig({
  testDir: './a11y-tests',
  use: {
    baseURL: 'http://localhost:3000',
  },
});
```

### 기본 접근성 테스트

```typescript
// a11y-tests/pages.spec.ts
import { test, expect } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

test.describe('Accessibility Tests', () => {
  test('home page should have no violations', async ({ page }) => {
    await page.goto('/');

    const results = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21aa'])
      .analyze();

    expect(results.violations).toEqual([]);
  });

  test('login page should have no violations', async ({ page }) => {
    await page.goto('/login');

    const results = await new AxeBuilder({ page })
      .include('main')
      .exclude('[data-a11y-skip]')
      .analyze();

    expect(results.violations).toEqual([]);
  });

  test('dashboard should be accessible after login', async ({ page }) => {
    // 로그인
    await page.goto('/login');
    await page.fill('[name="email"]', 'test@example.com');
    await page.fill('[name="password"]', 'password');
    await page.click('button[type="submit"]');
    await page.waitForURL('/dashboard');

    const results = await new AxeBuilder({ page }).analyze();

    // 위반 사항 상세 출력
    if (results.violations.length > 0) {
      console.log('Accessibility Violations:');
      results.violations.forEach(v => {
        console.log(`- ${v.id}: ${v.description}`);
        v.nodes.forEach(n => {
          console.log(`  Element: ${n.html}`);
          console.log(`  Fix: ${n.failureSummary}`);
        });
      });
    }

    expect(results.violations).toEqual([]);
  });
});
```

### 컴포넌트별 접근성 테스트

```typescript
// a11y-tests/components.spec.ts
import { test, expect } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

test.describe('Component Accessibility', () => {
  test.describe('Modal', () => {
    test('should trap focus', async ({ page }) => {
      await page.goto('/storybook?id=components-modal--default');
      await page.click('[data-testid="open-modal"]');

      const modal = page.locator('[role="dialog"]');
      await expect(modal).toBeFocused();

      // Tab 키로 포커스 순환 확인
      await page.keyboard.press('Tab');
      await expect(page.locator('.modal-close')).toBeFocused();

      await page.keyboard.press('Tab');
      await expect(page.locator('.modal-confirm')).toBeFocused();

      // 모달 외부로 포커스 이동 불가 확인
      await page.keyboard.press('Tab');
      await expect(modal).toBeFocused(); // 다시 모달로
    });

    test('should close on Escape', async ({ page }) => {
      await page.goto('/storybook?id=components-modal--default');
      await page.click('[data-testid="open-modal"]');

      await expect(page.locator('[role="dialog"]')).toBeVisible();
      await page.keyboard.press('Escape');
      await expect(page.locator('[role="dialog"]')).not.toBeVisible();
    });
  });

  test.describe('Form', () => {
    test('should have associated labels', async ({ page }) => {
      await page.goto('/register');

      const results = await new AxeBuilder({ page })
        .withRules(['label', 'form-field-multiple-labels'])
        .analyze();

      expect(results.violations).toEqual([]);
    });

    test('should announce errors to screen readers', async ({ page }) => {
      await page.goto('/register');
      await page.click('button[type="submit"]');

      // 에러 메시지가 aria-live로 발표되는지
      const errorRegion = page.locator('[aria-live="polite"]');
      await expect(errorRegion).toContainText('required');

      // 에러 필드가 aria-invalid를 가지는지
      const emailInput = page.locator('[name="email"]');
      await expect(emailInput).toHaveAttribute('aria-invalid', 'true');
    });
  });

  test.describe('Navigation', () => {
    test('should be keyboard navigable', async ({ page }) => {
      await page.goto('/');

      // Skip link 확인
      await page.keyboard.press('Tab');
      const skipLink = page.locator('[data-testid="skip-to-content"]');
      await expect(skipLink).toBeFocused();

      // 메뉴 네비게이션
      await page.keyboard.press('Tab');
      const nav = page.locator('nav');
      await expect(nav.locator('a').first()).toBeFocused();

      // 화살표 키로 메뉴 이동
      await page.keyboard.press('ArrowRight');
      await expect(nav.locator('a').nth(1)).toBeFocused();
    });
  });
});
```

## WCAG 체크리스트

```yaml
wcagChecklist:
  perceivable:
    - id: "1.1.1"
      name: "Non-text Content"
      level: A
      tests:
        - "모든 이미지에 alt 속성이 있는가?"
        - "장식용 이미지는 alt=''인가?"
        - "복잡한 이미지는 긴 설명이 있는가?"

    - id: "1.4.3"
      name: "Contrast (Minimum)"
      level: AA
      tests:
        - "텍스트 대비율이 4.5:1 이상인가?"
        - "큰 텍스트 대비율이 3:1 이상인가?"

    - id: "1.4.11"
      name: "Non-text Contrast"
      level: AA
      tests:
        - "UI 컴포넌트 대비율이 3:1 이상인가?"

  operable:
    - id: "2.1.1"
      name: "Keyboard"
      level: A
      tests:
        - "모든 기능이 키보드로 접근 가능한가?"
        - "키보드 트랩이 없는가?"

    - id: "2.4.7"
      name: "Focus Visible"
      level: AA
      tests:
        - "포커스 인디케이터가 보이는가?"

  understandable:
    - id: "3.1.1"
      name: "Language of Page"
      level: A
      tests:
        - "html에 lang 속성이 있는가?"

    - id: "3.3.1"
      name: "Error Identification"
      level: A
      tests:
        - "에러가 텍스트로 설명되는가?"

  robust:
    - id: "4.1.2"
      name: "Name, Role, Value"
      level: A
      tests:
        - "커스텀 컨트롤에 적절한 role이 있는가?"
        - "상태 변경이 전달되는가?"
```

## 접근성 리포트

```markdown
# 접근성 감사 리포트

## 요약

| 수준 | 통과 | 실패 | 해당없음 |
|------|------|------|----------|
| A    | 25   | 2    | 3        |
| AA   | 15   | 3    | 2        |
| AAA  | 8    | 5    | 7        |

WCAG 2.1 AA 준수율: 87%

## Critical 위반

### 1. 이미지 대체 텍스트 누락 (1.1.1)
- 위치: /products 페이지
- 요소: `<img src="product.jpg">`
- 해결: `alt="제품 이미지: [제품명]"` 추가

### 2. 색상 대비 미달 (1.4.3)
- 위치: 전역 버튼 텍스트
- 현재: 3.2:1
- 필요: 4.5:1
- 해결: 텍스트 색상을 #374151로 변경

### 3. 키보드 접근 불가 (2.1.1)
- 위치: 커스텀 드롭다운
- 문제: Enter 키로 선택 불가
- 해결: onKeyDown 핸들러 추가
```

## 출력 형식

```
♿ 접근성 테스트 완료

테스트 기준: WCAG 2.1 AA

결과:
✅ 40 rules passed
❌ 5 violations
⚠️ 3 needs review

위반 사항:
1. [Critical] color-contrast
   영향: 12 elements
   설명: 텍스트 색상 대비 부족
   위치: .btn-secondary, .text-muted

2. [Serious] image-alt
   영향: 3 elements
   설명: 이미지에 alt 텍스트 누락
   위치: /products 페이지

3. [Moderate] label
   영향: 2 elements
   설명: 폼 필드에 레이블 연결 안됨
   위치: /contact 폼

4. [Minor] link-name
   영향: 1 element
   설명: 링크에 접근 가능한 이름 없음
   위치: 소셜 아이콘

5. [Minor] heading-order
   영향: 1 element
   설명: 제목 레벨 순서 건너뜀

WCAG 준수율:
- Level A: 92%
- Level AA: 87%

권장 조치:
1. [P0] 버튼 텍스트 색상 변경
2. [P0] 이미지 alt 추가
3. [P1] 폼 레이블 연결

생성된 파일:
- reports/a11y-audit.html
- reports/a11y-violations.json
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/*.tsx",
        "command": "npx playwright test a11y-tests/"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-visual` - 시각적 테스트
- `/test-e2e` - E2E 테스트
- `/doc-accessibility` - 접근성 문서
