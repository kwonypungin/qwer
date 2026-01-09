---
name: project-monorepo
description: "모노레포 구성. Turborepo, Nx, pnpm workspace 설정. 패키지 관리, 빌드 최적화. Use for monorepo setup, workspace management. Keywords: monorepo, turborepo, nx, workspace, lerna."
---

# Monorepo Configuration

모노레포 구조를 설계하고 구성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: workspace-designer
    trigger: 워크스페이스 설계 시
    role: 패키지 구조 및 의존성 설계

  - name: pipeline-optimizer
    trigger: 빌드 최적화 시
    role: Turborepo 파이프라인 최적화

  - name: dependency-manager
    trigger: 의존성 관리 시
    role: 패키지 간 의존성 관리
```

## Turborepo 구성

```json
// turbo.json
{
  "$schema": "https://turbo.build/schema.json",
  "globalDependencies": ["**/.env.*local"],
  "pipeline": {
    "build": {
      "dependsOn": ["^build"],
      "outputs": ["dist/**", ".next/**", "!.next/cache/**"]
    },
    "lint": {
      "dependsOn": ["^lint"]
    },
    "test": {
      "dependsOn": ["build"],
      "outputs": ["coverage/**"]
    },
    "dev": {
      "cache": false,
      "persistent": true
    },
    "typecheck": {
      "dependsOn": ["^typecheck"]
    }
  }
}
```

## 프로젝트 구조

```
monorepo/
├── apps/
│   ├── web/                    # Next.js 웹 앱
│   │   ├── package.json
│   │   ├── next.config.js
│   │   └── src/
│   ├── api/                    # Express API 서버
│   │   ├── package.json
│   │   └── src/
│   └── admin/                  # 관리자 대시보드
│       ├── package.json
│       └── src/
├── packages/
│   ├── ui/                     # 공유 UI 컴포넌트
│   │   ├── package.json
│   │   └── src/
│   ├── config/                 # 공유 설정
│   │   ├── eslint/
│   │   ├── typescript/
│   │   └── tailwind/
│   ├── database/               # 데이터베이스 스키마
│   │   ├── package.json
│   │   └── prisma/
│   └── utils/                  # 유틸리티 함수
│       ├── package.json
│       └── src/
├── package.json
├── pnpm-workspace.yaml
├── turbo.json
└── .github/
    └── workflows/
```

## pnpm Workspace

```yaml
# pnpm-workspace.yaml
packages:
  - "apps/*"
  - "packages/*"
```

## 루트 package.json

```json
{
  "name": "monorepo",
  "private": true,
  "scripts": {
    "build": "turbo run build",
    "dev": "turbo run dev",
    "lint": "turbo run lint",
    "test": "turbo run test",
    "typecheck": "turbo run typecheck",
    "clean": "turbo run clean && rm -rf node_modules",
    "format": "prettier --write \"**/*.{ts,tsx,md}\""
  },
  "devDependencies": {
    "turbo": "^1.10.0",
    "prettier": "^3.0.0"
  },
  "packageManager": "pnpm@8.10.0",
  "engines": {
    "node": ">=18.0.0"
  }
}
```

## 패키지 설정 예시

```json
// packages/ui/package.json
{
  "name": "@repo/ui",
  "version": "0.0.0",
  "private": true,
  "main": "./dist/index.js",
  "types": "./dist/index.d.ts",
  "exports": {
    ".": {
      "import": "./dist/index.js",
      "require": "./dist/index.cjs"
    },
    "./button": {
      "import": "./dist/button.js",
      "require": "./dist/button.cjs"
    }
  },
  "scripts": {
    "build": "tsup src/index.ts --format esm,cjs --dts",
    "dev": "tsup src/index.ts --format esm,cjs --dts --watch",
    "lint": "eslint src",
    "typecheck": "tsc --noEmit"
  },
  "peerDependencies": {
    "react": "^18.0.0"
  },
  "devDependencies": {
    "@repo/config": "workspace:*",
    "tsup": "^8.0.0",
    "typescript": "^5.0.0"
  }
}
```

```json
// apps/web/package.json
{
  "name": "@repo/web",
  "version": "0.0.0",
  "private": true,
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "start": "next start",
    "lint": "next lint"
  },
  "dependencies": {
    "@repo/ui": "workspace:*",
    "@repo/utils": "workspace:*",
    "next": "^14.0.0",
    "react": "^18.0.0",
    "react-dom": "^18.0.0"
  },
  "devDependencies": {
    "@repo/config": "workspace:*"
  }
}
```

## 공유 설정

```javascript
// packages/config/eslint/index.js
module.exports = {
  extends: [
    "eslint:recommended",
    "plugin:@typescript-eslint/recommended",
    "prettier"
  ],
  parser: "@typescript-eslint/parser",
  plugins: ["@typescript-eslint"],
  rules: {
    "@typescript-eslint/no-unused-vars": ["error", { argsIgnorePattern: "^_" }]
  }
};

// packages/config/eslint/next.js
module.exports = {
  extends: ["./index.js", "next/core-web-vitals"],
};
```

```json
// packages/config/typescript/base.json
{
  "$schema": "https://json.schemastore.org/tsconfig",
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "lib": ["ES2022", "DOM", "DOM.Iterable"],
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "declaration": true,
    "declarationMap": true
  }
}
```

## GitHub Actions

```yaml
# .github/workflows/ci.yml
name: CI

on:
  push:
    branches: [main]
  pull_request:

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: pnpm/action-setup@v2
        with:
          version: 8

      - uses: actions/setup-node@v4
        with:
          node-version: 20
          cache: "pnpm"

      - name: Install dependencies
        run: pnpm install --frozen-lockfile

      - name: Build
        run: pnpm build

      - name: Lint
        run: pnpm lint

      - name: Test
        run: pnpm test
```

## 출력 형식

```
📦 모노레포 구성 완료

구조:
- Apps: 3개 (web, api, admin)
- Packages: 4개 (ui, config, database, utils)

빌드 도구: Turborepo
패키지 매니저: pnpm

파이프라인:
build → dependsOn: ^build
test → dependsOn: build
lint → parallel

캐시 설정:
✅ 로컬 캐시 활성화
✅ 원격 캐시 설정 가능 (Vercel)

생성된 파일:
- pnpm-workspace.yaml
- turbo.json
- package.json
- packages/config/*
- .github/workflows/ci.yml

명령어:
pnpm dev          # 모든 앱 개발 모드
pnpm build        # 전체 빌드
pnpm --filter web dev  # web 앱만 실행
```

## 관련 명령어

- `/project-init` - 프로젝트 초기화
- `/devops-ci` - CI 설정
- `/project-release` - 릴리즈 관리
