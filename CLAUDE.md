# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Conductor TDD Development System

TDD 기반 개발 자동화 시스템. conductor, agents, skills가 통합된 개발 환경.

### TDD 워크플로우

```
🔴 RED → 🟢 GREEN → 🔵 REFACTOR → ✋ Quality Gate
```

1. **🔴 RED**: 실패하는 테스트 먼저 작성
2. **🟢 GREEN**: 테스트 통과하는 최소 코드
3. **🔵 REFACTOR**: 테스트 유지하며 코드 개선
4. **✋ Quality Gate**: 커버리지 ≥80%, 린트 통과, 보안 검사

### 에이전트 자동 호출

| 시점 | 에이전트 |
|------|----------|
| 🔴 RED 태스크 | test-writer |
| 🟢 GREEN 태스크 | code-reviewer, security-auditor |
| 🔵 REFACTOR 태스크 | refactor-advisor |
| 커밋 전 | git-assistant |
| Phase 완료 | doc-generator |
| 트랙 생성 | spec-analyzer, plan-optimizer |

### Conductor 명령어

- `/tdd` - TDD 모드 활성화
- `/conductor-setup` - 프로젝트 초기화
- `/conductor-newTrack` - 새 트랙 생성
- `/conductor-implement` - TDD 구현
- `/conductor-status` - 진행 상황
- `/conductor-revert` - 롤백

## 빌드 및 테스트 명령어

```bash
# 테스트 실행
npm test                      # 전체 테스트
npm run test:unit             # 단위 테스트
npm run test:integration      # 통합 테스트
npm run test:coverage         # 커버리지 리포트

# 빌드
npm run build                 # 프로덕션 빌드
npm run dev                   # 개발 서버

# 린트
npm run lint                  # ESLint
npm run lint:fix              # 자동 수정
npm run format                # Prettier
```

## MCP 도구 활용

복잡한 작업 시 적절한 MCP 도구를 시기에 맞게 사용:

| MCP | 용도 |
|-----|------|
| **taskmaster** | 복잡한 작업 → 3개 이상 태스크 분리 필수 |
| **firecrawl** | 웹 스크래핑, URL 콘텐츠 분석 |
| **youtube** | 유튜브 영상/채널 정보 조회 |
| **canva** | 디자인 생성 및 템플릿 작업 |
| **ide** | VS Code 진단, Jupyter 코드 실행 |

## 코드 원칙

- **TDD First**: 테스트 먼저 작성
- **Single Responsibility**: 함수/클래스는 한 가지 역할만
- **Clean Code**: DRY, 모듈화, 의미 있는 네이밍
- 복잡한 변경 시 `implementation_plan.md` 작성

## 커밋 규칙

```bash
# TDD 커밋
test(track_id): 🔴 Add failing tests for [feature]
feat(track_id): 🟢 Implement [feature] to pass tests
refactor(track_id): 🔵 Clean up [feature] code

# Conductor 커밋
conductor(plan): Mark [task] as complete
conductor(track): Complete [track_id]
```

## 컨텍스트 경로

자동으로 참조되는 파일들:
- `conductor/workflow.md`, `conductor/tech-stack.md`
- `conductor/code_styleguides/`, `conductor/tracks/`
- `.claude/agents/`, `.claude/skills/conductor-tdd/`
