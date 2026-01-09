---
name: devops-ci
description: "CI 파이프라인 설계 및 구성. GitHub Actions, GitLab CI, Jenkins 지원. 빌드, 테스트, 린트 자동화. Use for CI pipeline setup, build automation. Keywords: ci, github-actions, gitlab-ci, jenkins, pipeline, build, automation."
---

# CI Pipeline

CI(Continuous Integration) 파이프라인을 설계하고 구성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: pipeline-designer
    trigger: 파이프라인 설계 시
    role: 프로젝트에 맞는 CI 파이프라인 설계

  - name: workflow-generator
    trigger: 워크플로우 생성 시
    role: GitHub Actions, GitLab CI 워크플로우 생성

  - name: cache-optimizer
    trigger: 캐시 최적화 시
    role: 빌드 캐시 및 의존성 캐시 최적화
```

## 실행 컨텍스트

### 자동 로드 파일
- `package.json` - 프로젝트 설정
- `conductor/tech-stack.md` - 기술 스택

## GitHub Actions

### 기본 CI 워크플로우

```yaml
# .github/workflows/ci.yml
name: CI

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main, develop]

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

env:
  NODE_VERSION: '20'
  PNPM_VERSION: '8'

jobs:
  lint:
    name: Lint
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Setup pnpm
        uses: pnpm/action-setup@v2
        with:
          version: ${{ env.PNPM_VERSION }}

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: ${{ env.NODE_VERSION }}
          cache: 'pnpm'

      - name: Install dependencies
        run: pnpm install --frozen-lockfile

      - name: Run ESLint
        run: pnpm lint

      - name: Run Prettier check
        run: pnpm format:check

  typecheck:
    name: Type Check
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Setup pnpm
        uses: pnpm/action-setup@v2
        with:
          version: ${{ env.PNPM_VERSION }}

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: ${{ env.NODE_VERSION }}
          cache: 'pnpm'

      - name: Install dependencies
        run: pnpm install --frozen-lockfile

      - name: Run TypeScript
        run: pnpm typecheck

  test:
    name: Test
    runs-on: ubuntu-latest
    needs: [lint, typecheck]
    services:
      postgres:
        image: postgres:15
        env:
          POSTGRES_USER: test
          POSTGRES_PASSWORD: test
          POSTGRES_DB: test
        ports:
          - 5432:5432
        options: >-
          --health-cmd pg_isready
          --health-interval 10s
          --health-timeout 5s
          --health-retries 5
      redis:
        image: redis:7
        ports:
          - 6379:6379

    steps:
      - uses: actions/checkout@v4

      - name: Setup pnpm
        uses: pnpm/action-setup@v2
        with:
          version: ${{ env.PNPM_VERSION }}

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: ${{ env.NODE_VERSION }}
          cache: 'pnpm'

      - name: Install dependencies
        run: pnpm install --frozen-lockfile

      - name: Run tests
        run: pnpm test:ci
        env:
          DATABASE_URL: postgresql://test:test@localhost:5432/test
          REDIS_URL: redis://localhost:6379

      - name: Upload coverage
        uses: codecov/codecov-action@v3
        with:
          files: ./coverage/lcov.info
          fail_ci_if_error: true

  build:
    name: Build
    runs-on: ubuntu-latest
    needs: [test]
    steps:
      - uses: actions/checkout@v4

      - name: Setup pnpm
        uses: pnpm/action-setup@v2
        with:
          version: ${{ env.PNPM_VERSION }}

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: ${{ env.NODE_VERSION }}
          cache: 'pnpm'

      - name: Install dependencies
        run: pnpm install --frozen-lockfile

      - name: Build
        run: pnpm build

      - name: Upload build artifacts
        uses: actions/upload-artifact@v4
        with:
          name: build-${{ github.sha }}
          path: dist/
          retention-days: 7
```

### 매트릭스 빌드

```yaml
jobs:
  test-matrix:
    name: Test (Node ${{ matrix.node }}, ${{ matrix.os }})
    runs-on: ${{ matrix.os }}
    strategy:
      fail-fast: false
      matrix:
        node: ['18', '20', '22']
        os: [ubuntu-latest, macos-latest, windows-latest]
        exclude:
          - os: windows-latest
            node: '18'

    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: ${{ matrix.node }}
      - run: npm ci
      - run: npm test
```

### PR 체크

```yaml
# .github/workflows/pr-check.yml
name: PR Check

on:
  pull_request:
    types: [opened, synchronize, reopened]

jobs:
  pr-title:
    name: PR Title Check
    runs-on: ubuntu-latest
    steps:
      - uses: amannn/action-semantic-pull-request@v5
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}

  size-check:
    name: PR Size Check
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0

      - name: Check PR size
        run: |
          ADDITIONS=$(git diff --numstat origin/${{ github.base_ref }}...HEAD | awk '{sum+=$1} END {print sum}')
          if [ "$ADDITIONS" -gt 500 ]; then
            echo "::warning::Large PR detected ($ADDITIONS lines added)"
          fi

  preview:
    name: Deploy Preview
    runs-on: ubuntu-latest
    needs: [pr-title]
    steps:
      - uses: actions/checkout@v4
      - name: Deploy to Preview
        run: echo "Deploy preview environment"
```

## GitLab CI

```yaml
# .gitlab-ci.yml
stages:
  - lint
  - test
  - build
  - deploy

variables:
  NODE_VERSION: "20"

.node-cache:
  cache:
    key:
      files:
        - pnpm-lock.yaml
    paths:
      - node_modules/
    policy: pull-push

lint:
  stage: lint
  image: node:${NODE_VERSION}
  extends: .node-cache
  script:
    - npm install -g pnpm
    - pnpm install --frozen-lockfile
    - pnpm lint
    - pnpm format:check
  rules:
    - if: $CI_PIPELINE_SOURCE == "merge_request_event"
    - if: $CI_COMMIT_BRANCH == "main"

test:
  stage: test
  image: node:${NODE_VERSION}
  extends: .node-cache
  services:
    - postgres:15
    - redis:7
  variables:
    POSTGRES_DB: test
    POSTGRES_USER: test
    POSTGRES_PASSWORD: test
    DATABASE_URL: postgresql://test:test@postgres:5432/test
    REDIS_URL: redis://redis:6379
  script:
    - npm install -g pnpm
    - pnpm install --frozen-lockfile
    - pnpm test:ci
  coverage: '/All files[^|]*\|[^|]*\s+([\d\.]+)/'
  artifacts:
    reports:
      junit: reports/junit.xml
      coverage_report:
        coverage_format: cobertura
        path: coverage/cobertura-coverage.xml

build:
  stage: build
  image: node:${NODE_VERSION}
  extends: .node-cache
  script:
    - npm install -g pnpm
    - pnpm install --frozen-lockfile
    - pnpm build
  artifacts:
    paths:
      - dist/
    expire_in: 1 week
  rules:
    - if: $CI_COMMIT_BRANCH == "main"
```

## 출력 형식

```
⚙️ CI 파이프라인 생성 완료

플랫폼: GitHub Actions

생성된 워크플로우:
- .github/workflows/ci.yml (메인 CI)
- .github/workflows/pr-check.yml (PR 체크)
- .github/workflows/release.yml (릴리즈)

파이프라인 구조:
┌─────────┐   ┌───────────┐   ┌──────────┐   ┌─────────┐
│  Lint   │──▶│ TypeCheck │──▶│   Test   │──▶│  Build  │
└─────────┘   └───────────┘   └──────────┘   └─────────┘
                                   │
                              ┌────┴────┐
                              │Coverage │
                              └─────────┘

예상 실행 시간: 5-8분
캐시 적용: pnpm, node_modules

다음 단계:
1. GitHub Secrets 설정 (CODECOV_TOKEN 등)
2. Branch protection rules 설정
3. Required status checks 활성화
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/.github/workflows/*.yml",
        "command": "actionlint"
      }
    ]
  }
}
```

## 관련 명령어

- `/devops-cd` - CD 파이프라인
- `/devops-docker` - Docker 구성
- `/test-unit` - 단위 테스트
