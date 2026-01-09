# /conductor-setup

프로젝트 Conductor TDD 환경 초기화

## 실행

이 명령어는 현재 프로젝트에 Conductor TDD 개발환경을 설정합니다.

## 생성되는 구조

```
conductor/
├── product.md           # 제품 정의
├── product-guidelines.md # 제품 가이드라인
├── tech-stack.md        # 기술 스택
├── workflow.md          # TDD 워크플로우
├── tracks.md            # 트랙 목록
├── tracks/              # 트랙 폴더
└── code_styleguides/    # 코드 스타일 가이드
    └── general.md

.claude/
├── settings.json        # Claude Code 설정
├── agents/              # TDD 에이전트
│   ├── test-writer.md
│   ├── code-reviewer.md
│   ├── security-auditor.md
│   ├── refactor-advisor.md
│   ├── git-assistant.md
│   ├── doc-generator.md
│   ├── spec-analyzer.md
│   └── plan-optimizer.md
├── skills/
│   └── conductor-tdd/
│       └── SKILL.md
└── commands/
    └── (이 파일들)
```

## 초기화 후 다음 단계

1. `conductor/product.md` - 제품 비전 작성
2. `conductor/tech-stack.md` - 기술 스택 확정
3. `/conductor-newTrack "기능 설명"` - 첫 트랙 생성
4. `/conductor-implement` - TDD로 구현 시작
