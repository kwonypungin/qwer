---
name: util-debug
description: "디버깅 도구 및 기법. 로그 분석, 스택 트레이스, 브레이크포인트, 메모리 디버깅. Use for debugging techniques. Keywords: debug, log, trace, breakpoint, inspect."
---

# Debugging Tools & Techniques

효과적인 디버깅 기법과 도구를 제공합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: log-analyzer
    trigger: 로그 분석 시
    role: 에러 로그 패턴 분석

  - name: stack-tracer
    trigger: 스택 트레이스 시
    role: 호출 스택 분석 및 원인 추적

  - name: memory-inspector
    trigger: 메모리 분석 시
    role: 메모리 누수 탐지 및 분석
```

## 구조화된 로깅

```typescript
// src/utils/logger.ts
import pino from 'pino';

interface LogContext {
  requestId?: string;
  userId?: string;
  action?: string;
  duration?: number;
  [key: string]: unknown;
}

const logger = pino({
  level: process.env.LOG_LEVEL || 'info',
  formatters: {
    level: (label) => ({ level: label }),
    bindings: () => ({}),
  },
  timestamp: pino.stdTimeFunctions.isoTime,
  redact: ['password', 'token', 'secret', 'authorization'],
});

export function createLogger(module: string) {
  const child = logger.child({ module });

  return {
    debug: (msg: string, ctx?: LogContext) => child.debug(ctx, msg),
    info: (msg: string, ctx?: LogContext) => child.info(ctx, msg),
    warn: (msg: string, ctx?: LogContext) => child.warn(ctx, msg),
    error: (msg: string, error?: Error, ctx?: LogContext) => {
      child.error(
        {
          ...ctx,
          error: {
            message: error?.message,
            stack: error?.stack,
            name: error?.name,
          },
        },
        msg
      );
    },
    // 타이머 기능
    time: (label: string) => {
      const start = performance.now();
      return {
        end: (ctx?: LogContext) => {
          const duration = performance.now() - start;
          child.info({ ...ctx, duration, timerLabel: label }, `Timer: ${label}`);
          return duration;
        },
      };
    },
  };
}

// 사용 예시
const log = createLogger('UserService');
log.info('User created', { userId: '123', action: 'create' });
```

## 에러 추적

```typescript
// src/utils/error-tracker.ts
interface ErrorContext {
  component: string;
  action: string;
  userId?: string;
  metadata?: Record<string, unknown>;
}

class ErrorTracker {
  private errors: Map<string, { count: number; lastSeen: Date; samples: Error[] }> = new Map();

  track(error: Error, context: ErrorContext): void {
    const key = `${error.name}:${error.message}`;
    const existing = this.errors.get(key);

    if (existing) {
      existing.count++;
      existing.lastSeen = new Date();
      if (existing.samples.length < 5) {
        existing.samples.push(error);
      }
    } else {
      this.errors.set(key, {
        count: 1,
        lastSeen: new Date(),
        samples: [error],
      });
    }

    // 콘솔 출력 (개발 환경)
    if (process.env.NODE_ENV === 'development') {
      console.group(`🔴 Error in ${context.component}`);
      console.error('Message:', error.message);
      console.error('Action:', context.action);
      console.error('Stack:', error.stack);
      if (context.metadata) {
        console.table(context.metadata);
      }
      console.groupEnd();
    }
  }

  getReport(): void {
    console.log('\n📊 Error Report');
    console.log('================');

    const sorted = [...this.errors.entries()].sort((a, b) => b[1].count - a[1].count);

    for (const [key, data] of sorted.slice(0, 10)) {
      console.log(`\n${key}`);
      console.log(`  Count: ${data.count}`);
      console.log(`  Last seen: ${data.lastSeen.toISOString()}`);
    }
  }
}

export const errorTracker = new ErrorTracker();
```

## 디버그 유틸리티

```typescript
// src/utils/debug.ts
const DEBUG = process.env.DEBUG === 'true';

export function inspect(label: string, value: unknown): void {
  if (!DEBUG) return;

  console.group(`🔍 ${label}`);
  console.dir(value, { depth: 5, colors: true });
  console.groupEnd();
}

export function trace(message: string): void {
  if (!DEBUG) return;

  console.group(`📍 ${message}`);
  console.trace();
  console.groupEnd();
}

export function assert(condition: boolean, message: string): asserts condition {
  if (!condition) {
    const error = new Error(`Assertion failed: ${message}`);
    console.error(error.stack);
    throw error;
  }
}

// 함수 실행 시간 측정 데코레이터
export function timed(target: any, key: string, descriptor: PropertyDescriptor) {
  const original = descriptor.value;

  descriptor.value = async function (...args: any[]) {
    const start = performance.now();
    try {
      return await original.apply(this, args);
    } finally {
      const duration = performance.now() - start;
      console.log(`⏱️ ${key}: ${duration.toFixed(2)}ms`);
    }
  };

  return descriptor;
}

// 호출 추적 데코레이터
export function logged(target: any, key: string, descriptor: PropertyDescriptor) {
  const original = descriptor.value;

  descriptor.value = function (...args: any[]) {
    console.log(`→ ${key}(`, args, ')');
    const result = original.apply(this, args);
    console.log(`← ${key}:`, result);
    return result;
  };

  return descriptor;
}
```

## VS Code 디버그 설정

```json
// .vscode/launch.json
{
  "version": "0.2.0",
  "configurations": [
    {
      "name": "Debug Current File",
      "type": "node",
      "request": "launch",
      "program": "${file}",
      "runtimeArgs": ["-r", "tsx/cjs"],
      "console": "integratedTerminal",
      "skipFiles": ["<node_internals>/**", "node_modules/**"]
    },
    {
      "name": "Debug Tests",
      "type": "node",
      "request": "launch",
      "program": "${workspaceFolder}/node_modules/vitest/vitest.mjs",
      "args": ["run", "--reporter=verbose"],
      "console": "integratedTerminal"
    },
    {
      "name": "Debug API Server",
      "type": "node",
      "request": "launch",
      "program": "${workspaceFolder}/src/server.ts",
      "runtimeArgs": ["-r", "tsx/cjs"],
      "env": {
        "NODE_ENV": "development",
        "DEBUG": "true"
      },
      "console": "integratedTerminal"
    },
    {
      "name": "Attach to Process",
      "type": "node",
      "request": "attach",
      "port": 9229,
      "skipFiles": ["<node_internals>/**"]
    }
  ],
  "compounds": [
    {
      "name": "Full Stack Debug",
      "configurations": ["Debug API Server"]
    }
  ]
}
```

## 조건부 브레이크포인트

```typescript
// 디버거 제어
export function debugBreak(condition: boolean = true): void {
  if (condition && DEBUG) {
    // eslint-disable-next-line no-debugger
    debugger;
  }
}

// 특정 조건에서만 디버거 중단
export function debugIf(
  predicate: () => boolean,
  context?: Record<string, unknown>
): void {
  if (DEBUG && predicate()) {
    if (context) {
      console.log('Debug context:', context);
    }
    debugger;
  }
}

// 카운터 기반 브레이크
const counters = new Map<string, number>();

export function debugAfter(key: string, count: number): void {
  const current = (counters.get(key) || 0) + 1;
  counters.set(key, current);

  if (DEBUG && current >= count) {
    console.log(`Debug break after ${count} calls to ${key}`);
    debugger;
  }
}
```

## 출력 형식

```
🔧 디버깅 도구 설정 완료

구성된 기능:
✅ 구조화된 로깅 (Pino)
✅ 에러 추적기
✅ 디버그 유틸리티
✅ VS Code 디버그 설정

로그 레벨: debug
민감 정보 마스킹: password, token, secret

디버그 명령어:
- DEBUG=true npm run dev
- node --inspect src/server.ts
- npm run debug

VS Code 구성:
- Debug Current File
- Debug Tests
- Debug API Server
- Attach to Process

사용 예시:
import { createLogger, inspect, trace } from './utils/debug';
const log = createLogger('MyModule');
log.debug('Processing', { itemId: 123 });
```

## 관련 명령어

- `/code-profiler` - 성능 프로파일링
- `/code-memory` - 메모리 분석
- `/devops-logging` - 로깅 시스템
