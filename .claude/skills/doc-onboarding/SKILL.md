---
name: doc-onboarding
description: "온보딩 문서 작성. 개발 환경 설정, 프로젝트 구조 가이드, 코딩 컨벤션, 팀 워크플로우. Use for onboarding documentation. Keywords: onboarding, getting-started, setup, guide, new-developer."
---

# Onboarding Documentation

새 팀원을 위한 온보딩 문서를 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: env-analyzer
    trigger: 환경 분석 시
    role: 개발 환경 요구사항 분석

  - name: structure-documenter
    trigger: 구조 문서화 시
    role: 프로젝트 구조 문서화

  - name: workflow-explainer
    trigger: 워크플로우 설명 시
    role: 팀 워크플로우 가이드 작성
```

## 온보딩 문서 템플릿

```markdown
# Developer Onboarding Guide

환영합니다! 이 문서는 빠르게 프로젝트에 기여할 수 있도록 도와줍니다.

## Day 1: 환경 설정

### 1. 필수 도구 설치

\`\`\`bash
# Homebrew (macOS)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 필수 도구
brew install git node@20 pnpm docker

# 선택 도구
brew install --cask visual-studio-code docker
\`\`\`

### 2. 저장소 클론

\`\`\`bash
git clone git@github.com:company/project.git
cd project
\`\`\`

### 3. 환경 변수 설정

\`\`\`bash
cp .env.example .env.local
# .env.local 파일을 편집하여 필요한 값 설정
\`\`\`

1Password 또는 팀 리드에게 다음 값 요청:
- `DATABASE_URL`
- `API_KEYS`
- AWS 자격증명

### 4. 의존성 설치 및 실행

\`\`\`bash
pnpm install
pnpm dev
\`\`\`

http://localhost:3000 에서 확인

## Day 2: 프로젝트 이해

### 프로젝트 구조

\`\`\`
project/
├── src/
│   ├── app/           # Next.js App Router
│   ├── components/    # UI 컴포넌트
│   ├── lib/           # 유틸리티 함수
│   ├── services/      # 비즈니스 로직
│   ├── types/         # TypeScript 타입
│   └── hooks/         # React 훅
├── tests/
│   ├── unit/          # 단위 테스트
│   ├── integration/   # 통합 테스트
│   └── e2e/           # E2E 테스트
├── docs/              # 문서
└── scripts/           # 스크립트
\`\`\`

### 핵심 파일

| 파일 | 설명 |
|-----|------|
| `src/app/layout.tsx` | 루트 레이아웃 |
| `src/lib/api.ts` | API 클라이언트 |
| `src/services/auth.ts` | 인증 서비스 |

### 아키텍처 다이어그램

[Architecture Docs](./architecture/README.md) 참조

## Day 3-5: 코딩 시작

### 코딩 컨벤션

**파일 명명:**
- 컴포넌트: `PascalCase.tsx`
- 유틸리티: `camelCase.ts`
- 테스트: `*.test.ts`

**코드 스타일:**
- ESLint + Prettier 자동 적용
- 커밋 전 자동 포맷팅 (husky)

\`\`\`typescript
// 좋은 예
export function calculateTotal(items: Item[]): number {
  return items.reduce((sum, item) => sum + item.price, 0);
}

// 피해야 할 예
export function calc(x: any) { return x.reduce((a, b) => a + b.price, 0) }
\`\`\`

### Git 워크플로우

\`\`\`bash
# 1. main에서 브랜치 생성
git checkout main
git pull
git checkout -b feature/TICKET-123-feature-name

# 2. 작업 및 커밋
git add .
git commit -m "feat(scope): add feature description"

# 3. PR 생성
git push -u origin feature/TICKET-123-feature-name
# GitHub에서 PR 생성
\`\`\`

**커밋 메시지 형식:**
\`\`\`
type(scope): description

[optional body]

[optional footer]
\`\`\`

Types: `feat`, `fix`, `docs`, `style`, `refactor`, `test`, `chore`

### PR 프로세스

1. PR 템플릿 작성
2. 최소 1명 리뷰 필요
3. CI 통과 필수
4. Squash merge

### 테스트 실행

\`\`\`bash
# 단위 테스트
pnpm test

# E2E 테스트
pnpm test:e2e

# 커버리지
pnpm test:coverage
\`\`\`

## Week 2: 심화

### 로컬 개발 팁

\`\`\`bash
# 데이터베이스 마이그레이션
pnpm db:migrate

# 시드 데이터
pnpm db:seed

# 로그 확인
pnpm logs
\`\`\`

### 디버깅

1. VS Code 디버거 설정 (.vscode/launch.json)
2. React DevTools
3. Network 탭 활용

### 유용한 링크

| 리소스 | 링크 |
|-------|------|
| API 문서 | [Swagger UI](/docs/api) |
| Figma 디자인 | [Figma Link] |
| Jira 보드 | [Jira Link] |
| Confluence | [Confluence Link] |
| Slack 채널 | #dev-team |

## 도움 요청

- **기술 질문**: #dev-questions Slack 채널
- **코드 리뷰**: PR에 팀원 태그
- **환경 문제**: #dev-support
- **긴급 문제**: 팀 리드에게 DM

## 첫 번째 PR 체크리스트

- [ ] 환경 설정 완료
- [ ] 로컬에서 앱 실행 확인
- [ ] 테스트 실행 방법 이해
- [ ] 커밋 컨벤션 이해
- [ ] PR 프로세스 이해
- [ ] 첫 번째 작은 PR 제출!

Good luck! 🎉
```

## 출력 형식

```
📚 온보딩 문서 생성 완료

생성된 문서:
- docs/onboarding/README.md
- docs/onboarding/environment-setup.md
- docs/onboarding/project-structure.md
- docs/onboarding/coding-conventions.md
- docs/onboarding/git-workflow.md
- docs/onboarding/useful-links.md

포함된 내용:
✅ Day 1: 환경 설정 가이드
✅ Day 2: 프로젝트 구조 이해
✅ Day 3-5: 코딩 시작 가이드
✅ Week 2: 심화 내용
✅ 유용한 링크 및 연락처
✅ 첫 PR 체크리스트
```

## 관련 명령어

- `/doc-readme` - README 생성
- `/doc-contributing` - 기여 가이드
- `/doc-architecture` - 아키텍처 문서
