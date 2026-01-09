---
name: test-e2e
description: "E2E 테스트 작성 및 실행. Playwright, Cypress 지원, 브라우저 자동화, 사용자 시나리오. Use for end-to-end testing, browser automation. Keywords: e2e, playwright, cypress, browser, automation, scenario."
---

# E2E Test

엔드투엔드 테스트를 작성하고 실행합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: e2e-scenario-generator
    trigger: 시나리오 생성 시
    role: 사용자 시나리오 기반 E2E 테스트 생성

  - name: page-object-builder
    trigger: 페이지 객체 생성 시
    role: Page Object Model 기반 테스트 구조화

  - name: visual-tester
    trigger: 시각적 테스트 시
    role: 스크린샷 비교 및 시각적 회귀 테스트
```

## Playwright (권장)

### 기본 설정

```typescript
// playwright.config.ts
import { defineConfig, devices } from '@playwright/test';

export default defineConfig({
  testDir: './e2e',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: [
    ['html', { outputFolder: 'playwright-report' }],
    ['junit', { outputFile: 'results/e2e.xml' }],
  ],
  use: {
    baseURL: 'http://localhost:3000',
    trace: 'on-first-retry',
    screenshot: 'only-on-failure',
    video: 'retain-on-failure',
  },
  projects: [
    { name: 'chromium', use: { ...devices['Desktop Chrome'] } },
    { name: 'firefox', use: { ...devices['Desktop Firefox'] } },
    { name: 'webkit', use: { ...devices['Desktop Safari'] } },
    { name: 'mobile', use: { ...devices['iPhone 13'] } },
  ],
  webServer: {
    command: 'npm run dev',
    url: 'http://localhost:3000',
    reuseExistingServer: !process.env.CI,
  },
});
```

### Page Object Model

```typescript
// e2e/pages/LoginPage.ts
import { Page, Locator } from '@playwright/test';

export class LoginPage {
  readonly page: Page;
  readonly emailInput: Locator;
  readonly passwordInput: Locator;
  readonly submitButton: Locator;
  readonly errorMessage: Locator;

  constructor(page: Page) {
    this.page = page;
    this.emailInput = page.getByLabel('Email');
    this.passwordInput = page.getByLabel('Password');
    this.submitButton = page.getByRole('button', { name: 'Sign in' });
    this.errorMessage = page.getByRole('alert');
  }

  async goto() {
    await this.page.goto('/login');
  }

  async login(email: string, password: string) {
    await this.emailInput.fill(email);
    await this.passwordInput.fill(password);
    await this.submitButton.click();
  }

  async expectError(message: string) {
    await expect(this.errorMessage).toContainText(message);
  }
}
```

### E2E 테스트

```typescript
// e2e/tests/auth.spec.ts
import { test, expect } from '@playwright/test';
import { LoginPage } from '../pages/LoginPage';
import { DashboardPage } from '../pages/DashboardPage';

test.describe('Authentication Flow', () => {
  test('successful login redirects to dashboard', async ({ page }) => {
    const loginPage = new LoginPage(page);
    const dashboardPage = new DashboardPage(page);

    await loginPage.goto();
    await loginPage.login('user@example.com', 'password123');

    await expect(page).toHaveURL('/dashboard');
    await expect(dashboardPage.welcomeMessage).toContainText('Welcome');
  });

  test('invalid credentials shows error', async ({ page }) => {
    const loginPage = new LoginPage(page);

    await loginPage.goto();
    await loginPage.login('user@example.com', 'wrongpassword');

    await loginPage.expectError('Invalid email or password');
    await expect(page).toHaveURL('/login');
  });

  test('protected route redirects to login', async ({ page }) => {
    await page.goto('/dashboard');
    await expect(page).toHaveURL('/login?redirect=/dashboard');
  });
});

test.describe('User Registration', () => {
  test('complete registration flow', async ({ page }) => {
    // Step 1: Navigate to registration
    await page.goto('/register');

    // Step 2: Fill form
    await page.getByLabel('Name').fill('John Doe');
    await page.getByLabel('Email').fill('john@example.com');
    await page.getByLabel('Password').fill('SecurePass123!');
    await page.getByLabel('Confirm Password').fill('SecurePass123!');

    // Step 3: Accept terms
    await page.getByLabel('I agree to the Terms').check();

    // Step 4: Submit
    await page.getByRole('button', { name: 'Create Account' }).click();

    // Step 5: Verify redirect to verification page
    await expect(page).toHaveURL('/verify-email');
    await expect(page.getByText('Check your email')).toBeVisible();
  });
});
```

### 복잡한 사용자 시나리오

```typescript
// e2e/tests/checkout.spec.ts
test.describe('E-commerce Checkout Flow', () => {
  test.beforeEach(async ({ page }) => {
    // 로그인된 상태로 시작
    await page.goto('/login');
    await page.getByLabel('Email').fill('customer@example.com');
    await page.getByLabel('Password').fill('password');
    await page.getByRole('button', { name: 'Sign in' }).click();
    await expect(page).toHaveURL('/');
  });

  test('complete purchase flow', async ({ page }) => {
    // 1. 상품 검색
    await page.getByPlaceholder('Search products').fill('laptop');
    await page.keyboard.press('Enter');
    await expect(page.getByTestId('search-results')).toBeVisible();

    // 2. 상품 선택
    await page.getByText('MacBook Pro 14"').click();
    await expect(page).toHaveURL(/\/products\//);

    // 3. 장바구니 추가
    await page.getByRole('button', { name: 'Add to Cart' }).click();
    await expect(page.getByTestId('cart-count')).toHaveText('1');

    // 4. 장바구니로 이동
    await page.getByTestId('cart-icon').click();
    await expect(page).toHaveURL('/cart');

    // 5. 체크아웃 진행
    await page.getByRole('button', { name: 'Proceed to Checkout' }).click();

    // 6. 배송 정보 입력
    await page.getByLabel('Address').fill('123 Main St');
    await page.getByLabel('City').fill('Seoul');
    await page.getByLabel('Postal Code').fill('12345');
    await page.getByRole('button', { name: 'Continue' }).click();

    // 7. 결제 (테스트 카드)
    const stripeFrame = page.frameLocator('iframe[name^="__privateStripe"]');
    await stripeFrame.getByPlaceholder('Card number').fill('4242424242424242');
    await stripeFrame.getByPlaceholder('MM / YY').fill('12/25');
    await stripeFrame.getByPlaceholder('CVC').fill('123');

    // 8. 주문 완료
    await page.getByRole('button', { name: 'Place Order' }).click();

    // 9. 확인
    await expect(page).toHaveURL(/\/orders\//);
    await expect(page.getByText('Order Confirmed')).toBeVisible();
    await expect(page.getByText('MacBook Pro 14"')).toBeVisible();
  });
});
```

### API Mocking

```typescript
// e2e/tests/with-mock.spec.ts
test('handles API errors gracefully', async ({ page }) => {
  // API 에러 모킹
  await page.route('**/api/products', async (route) => {
    await route.fulfill({
      status: 500,
      contentType: 'application/json',
      body: JSON.stringify({ error: 'Internal Server Error' }),
    });
  });

  await page.goto('/products');

  await expect(page.getByText('Something went wrong')).toBeVisible();
  await expect(page.getByRole('button', { name: 'Retry' })).toBeVisible();
});
```

## 출력 형식

```
🎭 E2E 테스트 완료

환경:
- Browser: Chromium, Firefox, WebKit
- Viewport: Desktop, Mobile

테스트 결과:
✅ 24 passed
❌ 1 failed
⏭️ 2 skipped
⏱️ 45.3s

브라우저별:
- Chromium: 8/8 ✅
- Firefox: 8/8 ✅
- WebKit: 7/8 ⚠️
- Mobile: 7/8 ⚠️

실패한 테스트:
1. Checkout Flow › complete purchase › WebKit
   Timeout waiting for Stripe iframe

스크린샷:
- screenshots/checkout-failure.png

비디오:
- videos/checkout-failure.webm

생성된 파일:
- playwright-report/index.html
- results/e2e.xml
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/pages/**/*.tsx",
        "command": "npx playwright test --grep @smoke"
      }
    ]
  }
}
```

## 관련 명령어

- `/test-visual` - 시각적 회귀 테스트
- `/test-accessibility` - 접근성 테스트
- `/test-performance` - 성능 테스트
