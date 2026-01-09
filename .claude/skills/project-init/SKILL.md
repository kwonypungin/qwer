---
name: project-init
description: "프로젝트 초기화. 기술 스택 선택, 디렉토리 구조, 설정 파일 생성, 개발 환경 구성. Use for project initialization. Keywords: init, initialize, setup, scaffold, boilerplate."
---

# Project Initialization

새 프로젝트를 초기화하고 개발 환경을 구성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: stack-selector
    trigger: 기술 스택 선택 시
    role: 요구사항에 맞는 기술 스택 추천

  - name: structure-generator
    trigger: 구조 생성 시
    role: 프로젝트 디렉토리 구조 생성

  - name: config-builder
    trigger: 설정 생성 시
    role: 설정 파일 및 환경 구성
```

## 초기화 프로세스

```yaml
initializationSteps:
  1_requirements:
    questions:
      - "프로젝트 유형은? (Web App, API, CLI, Library)"
      - "프론트엔드 프레임워크는? (React, Vue, None)"
      - "백엔드 프레임워크는? (Express, Fastify, NestJS)"
      - "데이터베이스는? (PostgreSQL, MongoDB, None)"

  2_structure:
    create:
      - src/
      - tests/
      - docs/
      - scripts/

  3_configuration:
    generate:
      - package.json
      - tsconfig.json
      - .eslintrc.js
      - .prettierrc
      - .gitignore
      - .env.example

  4_tooling:
    setup:
      - Git hooks (husky)
      - Linting (ESLint)
      - Formatting (Prettier)
      - Testing (Vitest)
```

## package.json 템플릿

```json
{
  "name": "{{PROJECT_NAME}}",
  "version": "0.1.0",
  "description": "{{DESCRIPTION}}",
  "type": "module",
  "main": "dist/index.js",
  "types": "dist/index.d.ts",
  "scripts": {
    "dev": "tsx watch src/index.ts",
    "build": "tsup src/index.ts --format esm,cjs --dts",
    "start": "node dist/index.js",
    "test": "vitest",
    "test:coverage": "vitest --coverage",
    "lint": "eslint src --ext .ts,.tsx",
    "lint:fix": "eslint src --ext .ts,.tsx --fix",
    "format": "prettier --write \"src/**/*.{ts,tsx}\"",
    "format:check": "prettier --check \"src/**/*.{ts,tsx}\"",
    "typecheck": "tsc --noEmit",
    "prepare": "husky"
  },
  "dependencies": {},
  "devDependencies": {
    "@types/node": "^20.0.0",
    "typescript": "^5.3.0",
    "tsx": "^4.0.0",
    "tsup": "^8.0.0",
    "vitest": "^1.0.0",
    "@vitest/coverage-v8": "^1.0.0",
    "eslint": "^8.56.0",
    "@typescript-eslint/eslint-plugin": "^6.0.0",
    "@typescript-eslint/parser": "^6.0.0",
    "prettier": "^3.2.0",
    "husky": "^9.0.0",
    "lint-staged": "^15.0.0"
  },
  "lint-staged": {
    "*.{ts,tsx}": [
      "eslint --fix",
      "prettier --write"
    ]
  },
  "engines": {
    "node": ">=18.0.0"
  }
}
```

## tsconfig.json 템플릿

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "lib": ["ES2022"],
    "outDir": "dist",
    "rootDir": "src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true,
    "resolveJsonModule": true,
    "declaration": true,
    "declarationMap": true,
    "sourceMap": true,
    "noUnusedLocals": true,
    "noUnusedParameters": true,
    "noImplicitReturns": true,
    "noFallthroughCasesInSwitch": true,
    "paths": {
      "@/*": ["./src/*"]
    }
  },
  "include": ["src/**/*"],
  "exclude": ["node_modules", "dist"]
}
```

## 디렉토리 구조

```
{{PROJECT_NAME}}/
├── src/
│   ├── index.ts           # Entry point
│   ├── config/            # Configuration
│   │   ├── index.ts
│   │   └── env.ts
│   ├── lib/               # Utilities
│   ├── services/          # Business logic
│   ├── types/             # TypeScript types
│   └── utils/             # Helper functions
├── tests/
│   ├── unit/
│   ├── integration/
│   └── setup.ts
├── docs/
│   └── README.md
├── scripts/
│   └── setup.sh
├── .github/
│   └── workflows/
│       └── ci.yml
├── .husky/
│   └── pre-commit
├── package.json
├── tsconfig.json
├── .eslintrc.js
├── .prettierrc
├── .gitignore
├── .env.example
└── README.md
```

## Git Hooks

```bash
#!/bin/sh
# .husky/pre-commit

npx lint-staged
```

```bash
#!/bin/sh
# .husky/commit-msg

npx --no -- commitlint --edit "$1"
```

## 초기화 스크립트

```bash
#!/bin/bash
# scripts/setup.sh

echo "🚀 프로젝트 초기화 중..."

# 의존성 설치
pnpm install

# Git hooks 설정
pnpm prepare

# 환경 변수 파일 생성
if [ ! -f .env ]; then
  cp .env.example .env
  echo "✅ .env 파일 생성됨"
fi

# TypeScript 컴파일 확인
pnpm typecheck
echo "✅ TypeScript 설정 확인 완료"

# 린트 확인
pnpm lint
echo "✅ ESLint 설정 확인 완료"

# 테스트 실행
pnpm test run
echo "✅ 테스트 설정 확인 완료"

echo ""
echo "🎉 프로젝트 초기화 완료!"
echo ""
echo "다음 명령어로 시작하세요:"
echo "  pnpm dev     - 개발 서버 시작"
echo "  pnpm test    - 테스트 실행"
echo "  pnpm build   - 프로덕션 빌드"
```

## 출력 형식

```
🚀 프로젝트 초기화 완료

프로젝트: my-awesome-app
유형: Web Application

기술 스택:
- Runtime: Node.js 20
- Language: TypeScript 5.3
- Package Manager: pnpm
- Test Framework: Vitest
- Linter: ESLint + Prettier

생성된 파일: 25개
설정된 도구:
✅ TypeScript
✅ ESLint + Prettier
✅ Vitest
✅ Husky (Git Hooks)
✅ lint-staged
✅ CI (GitHub Actions)

다음 단계:
1. .env 파일 설정
2. pnpm dev 실행
3. 첫 번째 기능 개발!
```

## 관련 명령어

- `/project-scaffold` - 스캐폴딩
- `/devops-ci` - CI 설정
- `/doc-readme` - README 생성
