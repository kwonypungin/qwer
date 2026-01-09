---
name: conductor-tdd
description: "Conductor TDD 개발 자동화. 기능 개발, 계획 수립, TDD 구현, 테스트 작성, 코드 리뷰, 리팩토링 시 사용. Use when planning features, implementing code, writing tests, reviewing code, refactoring, or managing development workflow. Keywords: plan, implement, test, TDD, red-green-refactor, conductor, track, phase, quality gate."
---

# Conductor TDD Development System

conductor와 agents가 통합된 TDD 기반 개발 자동화 시스템입니다.

## 시스템 개요

```
┌─────────────────────────────────────────────────────────────────┐
│                 Conductor + Agents + Skill                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  [Skill: conductor-tdd]                                          │
│       │                                                          │
│       ├── /conductor-setup → 프로젝트 초기화                     │
│       │                                                          │
│       ├── /conductor-newTrack                                    │
│       │       ├── [Agent: spec-analyzer] → spec.md 분석          │
│       │       └── [Agent: plan-optimizer] → plan.md 최적화       │
│       │                                                          │
│       ├── /conductor-implement                                   │
│       │       │                                                  │
│       │       ├─ 🔴 RED ────────────────────────────────────────│
│       │       │   └── [Agent: test-writer] 테스트 먼저 작성      │
│       │       │                                                  │
│       │       ├─ 🟢 GREEN ──────────────────────────────────────│
│       │       │   ├── [Agent: code-reviewer] 코드 리뷰           │
│       │       │   └── [Agent: security-auditor] 보안 검사        │
│       │       │                                                  │
│       │       ├─ 🔵 REFACTOR ───────────────────────────────────│
│       │       │   └── [Agent: refactor-advisor] 리팩토링 조언    │
│       │       │                                                  │
│       │       ├─ Quality Gate ──────────────────────────────────│
│       │       │   └── [Agent: security-auditor] 최종 검증        │
│       │       │                                                  │
│       │       ├─ Commit ────────────────────────────────────────│
│       │       │   └── [Agent: git-assistant] 커밋 검증           │
│       │       │                                                  │
│       │       └─ Phase 완료 ────────────────────────────────────│
│       │           └── [Agent: doc-generator] 문서 업데이트       │
│       │                                                          │
│       ├── /conductor-status → 진행 상황 확인                     │
│       └── /conductor-revert → 롤백                               │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## 핵심 파일 참조

### Conductor 파일

- `conductor/product.md` - 제품 정의
- `conductor/product-guidelines.md` - 제품 가이드라인
- `conductor/tech-stack.md` - 기술 스택
- `conductor/workflow.md` - TDD 워크플로우 규칙
- `conductor/code_styleguides/` - 코드 스타일 가이드
- `conductor/tracks.md` - 트랙 목록
- `conductor/tracks/<track_id>/spec.md` - 트랙별 스펙
- `conductor/tracks/<track_id>/plan.md` - 트랙별 계획
- `conductor/tracks/<track_id>/metadata.json` - 트랙 메타데이터

### Agent 파일

- `.claude/agents/test-writer.md` - 🔴 RED 테스트 작성
- `.claude/agents/code-reviewer.md` - 코드 리뷰
- `.claude/agents/security-auditor.md` - 보안 감사
- `.claude/agents/refactor-advisor.md` - 🔵 REFACTOR 조언
- `.claude/agents/spec-analyzer.md` - 스펙 분석
- `.claude/agents/plan-optimizer.md` - 계획 최적화
- `.claude/agents/doc-generator.md` - 문서 생성
- `.claude/agents/git-assistant.md` - Git 커밋 관리

## TDD 워크플로우

### 🔴 RED Phase (테스트 먼저)

1. `spec.md` 요구사항 분석
2. `test-writer` 에이전트로 실패하는 테스트 작성
3. 테스트 실행 → 실패 확인 ❌
4. 커밋: `test(track_id): 🔴 Add failing tests for [feature]`

### 🟢 GREEN Phase (최소 구현)

1. 테스트 통과하는 최소한의 코드 작성
2. `code-reviewer` 에이전트로 코드 리뷰
3. `security-auditor` 에이전트로 보안 검사
4. 테스트 실행 → 통과 확인 ✅
5. 커밋: `feat(track_id): 🟢 Implement [feature] to pass tests`

### 🔵 REFACTOR Phase (코드 개선)

1. `refactor-advisor` 에이전트로 개선점 분석
2. 테스트 유지하며 코드 품질 개선
3. 테스트 실행 → 계속 통과 ✅
4. 커밋: `refactor(track_id): 🔵 Clean up [feature] code`

### Quality Gate (검증)

1. `security-auditor` 최종 보안 검사
2. 커버리지 ≥80% 확인
3. 모든 테스트 통과 확인
4. 린트/포맷 검사 통과
5. `plan.md` 체크박스 업데이트
6. 커밋: `conductor(plan): Mark [task] as complete`

## 명령어 연동

### /conductor-setup

프로젝트 초기화. conductor/ 폴더 구조 생성.

### /conductor-newTrack "기능 설명"

새 트랙 생성:

1. `spec-analyzer` 에이전트가 요구사항 분석
2. `plan-optimizer` 에이전트가 계획 최적화
3. `conductor/tracks/<track_id>/` 폴더 생성
4. `spec.md`, `plan.md`, `metadata.json` 생성

### /conductor-implement

TDD로 구현:

1. `plan.md`에서 다음 태스크 확인
2. TDD 사이클 실행 (🔴→🟢→🔵)
3. 각 에이전트 자동 호출
4. Quality Gate 검증
5. 체크박스 업데이트

### /conductor-status

진행 상황 확인:

- 전체 트랙 진행률
- 현재 Phase/Task
- 다음 작업 안내

### /conductor-revert

롤백:

- Git 히스토리 분석
- 선택적 롤백 실행
- `plan.md` 상태 복원

## 에이전트 자동 호출 규칙

| 시점 | 에이전트 | 역할 |
|------|----------|------|
| 트랙 생성 | spec-analyzer | 스펙 분석 |
| 계획 생성 | plan-optimizer | 계획 최적화 |
| 🔴 RED 태스크 | test-writer | 테스트 작성 |
| 🟢 GREEN 태스크 | code-reviewer | 코드 리뷰 |
| 🟢 GREEN 태스크 | security-auditor | 보안 검사 |
| 🔵 REFACTOR 태스크 | refactor-advisor | 리팩토링 조언 |
| Quality Gate | security-auditor | 최종 검증 |
| 커밋 전 | git-assistant | 커밋 메시지 검증 |
| Phase 완료 | doc-generator | 문서 업데이트 |

## 커밋 메시지 형식

### TDD 단계별 커밋

```
test(track_id): 🔴 Add failing tests for [feature]
feat(track_id): 🟢 Implement [feature] to pass tests
refactor(track_id): 🔵 Clean up [feature] code
```

### Conductor 관련 커밋

```
conductor(setup): Initialize conductor project
conductor(track): Create track [track_id]
conductor(plan): Mark [task] as complete
conductor(implement): Complete phase [phase_name]
```

## Quality Gate 체크리스트

### TDD 준수

- [ ] 🔴 테스트가 먼저 작성되고 실패함
- [ ] 🟢 최소 코드로 테스트 통과
- [ ] 🔵 테스트 유지하며 리팩토링
- [ ] 커버리지 ≥80%

### 빌드 & 테스트

- [ ] 빌드 성공
- [ ] 모든 테스트 통과 (100%)
- [ ] Flaky 테스트 없음

### 코드 품질

- [ ] 린트 통과
- [ ] 타입 체크 통과
- [ ] 포맷 일관성

### 보안

- [ ] OWASP Top 10 검사 통과
- [ ] 민감 데이터 노출 없음
- [ ] 취약한 의존성 없음
