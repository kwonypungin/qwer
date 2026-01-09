---
name: util-test-runner
description: "테스트 실행 자동화. 테스트 선택적 실행, 관련 테스트 찾기, 병렬 실행, 리포트 생성. Use for test execution. Keywords: test, run, jest, vitest, parallel."
---

# Test Runner Automation

효율적인 테스트 실행과 관리 도구를 제공합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: test-selector
    trigger: 테스트 선택 시
    role: 변경된 파일에 관련된 테스트 찾기

  - name: parallel-executor
    trigger: 병렬 실행 시
    role: 테스트 분산 및 병렬 실행

  - name: report-generator
    trigger: 리포트 생성 시
    role: 테스트 결과 리포트 생성
```

## 스마트 테스트 실행

```typescript
// scripts/smart-test.ts
import { execSync } from 'child_process';
import * as path from 'path';

interface TestOptions {
  changed?: boolean;      // 변경된 파일만 테스트
  related?: string[];     // 특정 파일 관련 테스트
  pattern?: string;       // 테스트 이름 패턴
  coverage?: boolean;     // 커버리지 포함
  watch?: boolean;        // 워치 모드
  parallel?: number;      // 병렬 워커 수
  bail?: boolean;         // 첫 실패 시 중단
  updateSnapshots?: boolean;
}

export function runTests(options: TestOptions = {}): void {
  const args: string[] = ['vitest', 'run'];

  // 변경된 파일 관련 테스트만 실행
  if (options.changed) {
    args.push('--changed');
  }

  // 특정 파일 관련 테스트
  if (options.related?.length) {
    const relatedFiles = options.related.join(' ');
    args.push('--related', relatedFiles);
  }

  // 패턴 매칭
  if (options.pattern) {
    args.push('-t', options.pattern);
  }

  // 커버리지
  if (options.coverage) {
    args.push('--coverage');
  }

  // 워치 모드
  if (options.watch) {
    args[1] = 'watch';
  }

  // 병렬 실행
  if (options.parallel) {
    args.push('--pool', 'threads', '--poolOptions.threads.maxThreads', String(options.parallel));
  }

  // 첫 실패 시 중단
  if (options.bail) {
    args.push('--bail');
  }

  // 스냅샷 업데이트
  if (options.updateSnapshots) {
    args.push('-u');
  }

  const command = `npx ${args.join(' ')}`;
  console.log(`🧪 Running: ${command}\n`);

  try {
    execSync(command, { stdio: 'inherit' });
  } catch (error) {
    process.exit(1);
  }
}

// 관련 테스트 찾기
export function findRelatedTests(files: string[]): string[] {
  const testPatterns = [
    (f: string) => f.replace(/\.tsx?$/, '.test.$1'),
    (f: string) => f.replace(/\.tsx?$/, '.spec.$1'),
    (f: string) => f.replace(/src\//, '__tests__/'),
  ];

  const relatedTests: string[] = [];

  for (const file of files) {
    for (const pattern of testPatterns) {
      const testFile = pattern(file);
      // 테스트 파일 존재 확인
      try {
        require.resolve(path.resolve(testFile));
        relatedTests.push(testFile);
      } catch {
        // 파일 없음
      }
    }
  }

  return relatedTests;
}
```

## Vitest 설정

```typescript
// vitest.config.ts
import { defineConfig } from 'vitest/config';
import react from '@vitejs/plugin-react';
import tsconfigPaths from 'vite-tsconfig-paths';

export default defineConfig({
  plugins: [react(), tsconfigPaths()],
  test: {
    // 환경
    environment: 'jsdom',

    // 글로벌 설정
    globals: true,
    setupFiles: ['./vitest.setup.ts'],

    // 포함/제외
    include: ['src/**/*.{test,spec}.{ts,tsx}'],
    exclude: ['node_modules', 'dist', 'e2e'],

    // 커버리지
    coverage: {
      provider: 'v8',
      reporter: ['text', 'html', 'lcov'],
      include: ['src/**/*.{ts,tsx}'],
      exclude: [
        'src/**/*.d.ts',
        'src/**/*.test.{ts,tsx}',
        'src/**/*.stories.{ts,tsx}',
        'src/mocks/**',
      ],
      thresholds: {
        lines: 80,
        functions: 80,
        branches: 80,
        statements: 80,
      },
    },

    // 병렬 실행
    pool: 'threads',
    poolOptions: {
      threads: {
        singleThread: false,
        maxThreads: 4,
        minThreads: 1,
      },
    },

    // 리포터
    reporters: ['verbose', 'html'],
    outputFile: {
      html: './coverage/test-report.html',
    },

    // 타임아웃
    testTimeout: 10000,
    hookTimeout: 10000,

    // 스냅샷
    snapshotFormat: {
      escapeString: false,
      printBasicPrototype: false,
    },
  },
});
```

## 테스트 유틸리티

```typescript
// vitest.setup.ts
import '@testing-library/jest-dom/vitest';
import { cleanup } from '@testing-library/react';
import { afterEach, beforeAll, vi } from 'vitest';

// React 테스트 정리
afterEach(() => {
  cleanup();
});

// Mock 초기화
beforeAll(() => {
  // fetch mock
  global.fetch = vi.fn();

  // localStorage mock
  const storage: Record<string, string> = {};
  vi.stubGlobal('localStorage', {
    getItem: vi.fn((key: string) => storage[key] ?? null),
    setItem: vi.fn((key: string, value: string) => {
      storage[key] = value;
    }),
    removeItem: vi.fn((key: string) => {
      delete storage[key];
    }),
    clear: vi.fn(() => {
      Object.keys(storage).forEach((key) => delete storage[key]);
    }),
  });

  // 콘솔 에러 무시 (옵션)
  vi.spyOn(console, 'error').mockImplementation(() => {});
});
```

## CLI 스크립트

```bash
#!/bin/bash
# scripts/test.sh

COMMAND=${1:-run}
shift

case $COMMAND in
  run)
    # 기본 실행
    npx vitest run "$@"
    ;;

  watch)
    # 워치 모드
    npx vitest watch "$@"
    ;;

  ui)
    # UI 모드
    npx vitest --ui "$@"
    ;;

  coverage)
    # 커버리지 포함
    npx vitest run --coverage "$@"
    ;;

  changed)
    # 변경된 파일만
    npx vitest run --changed "$@"
    ;;

  related)
    # 특정 파일 관련
    FILES=$1
    shift
    npx vitest run --related "$FILES" "$@"
    ;;

  file)
    # 특정 파일만
    npx vitest run "$@"
    ;;

  pattern)
    # 패턴 매칭
    PATTERN=$1
    shift
    npx vitest run -t "$PATTERN" "$@"
    ;;

  debug)
    # 디버그 모드
    node --inspect-brk node_modules/.bin/vitest run "$@"
    ;;

  *)
    echo "Usage: test.sh <command> [args]"
    echo ""
    echo "Commands:"
    echo "  run          - Run all tests"
    echo "  watch        - Run in watch mode"
    echo "  ui           - Open Vitest UI"
    echo "  coverage     - Run with coverage"
    echo "  changed      - Run tests for changed files"
    echo "  related <f>  - Run tests related to file"
    echo "  file <f>     - Run specific test file"
    echo "  pattern <p>  - Run tests matching pattern"
    echo "  debug        - Run with debugger attached"
    ;;
esac
```

## npm 스크립트

```json
{
  "scripts": {
    "test": "vitest run",
    "test:watch": "vitest watch",
    "test:ui": "vitest --ui",
    "test:coverage": "vitest run --coverage",
    "test:changed": "vitest run --changed",
    "test:debug": "node --inspect-brk node_modules/.bin/vitest run",
    "test:unit": "vitest run --dir src/utils src/hooks",
    "test:integration": "vitest run --dir src/__tests__/integration",
    "test:e2e": "playwright test"
  }
}
```

## 출력 형식

```
🧪 테스트 실행 결과

모드: 관련 테스트
대상 파일: src/hooks/useAuth.ts

실행된 테스트:
├── src/hooks/__tests__/useAuth.test.ts
├── src/pages/__tests__/Login.test.tsx
└── src/components/__tests__/AuthProvider.test.tsx

결과:
✅ 통과: 24
❌ 실패: 0
⏭️ 스킵: 2

커버리지:
- Statements: 85.2% (목표: 80%)
- Branches: 78.5% (목표: 80%) ⚠️
- Functions: 92.1% (목표: 80%)
- Lines: 84.8% (목표: 80%)

실행 시간: 3.2초

리포트:
- coverage/test-report.html
- coverage/lcov-report/index.html
```

## 관련 명령어

- `/test-unit` - 단위 테스트 작성
- `/test-integration` - 통합 테스트 작성
- `/code-coverage` - 커버리지 분석
