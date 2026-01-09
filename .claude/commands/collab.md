---
name: collab
description: "4-AI 협업 시작 (Plan → Auto-accept 패턴)"
arguments:
  - name: task
    description: "작업 설명"
    required: true
---

# /collab - 4-AI 협업 시작

## 실행 흐름

```
/collab "$ARGUMENTS"

1. [REFLECTION] 프롬프트 성찰
2. [PLAN MODE] Researcher + Architect 계획 수립
3. [AUTO-ACCEPT] Coder 1-shot 구현
4. [VERIFY] Runner 자동 검증
5. [REVIEW] Architect 최종 리뷰
6. [SIMPLIFY] 코드 단순화
7. [REFLECT] 최종 성찰 + 학습 기록
```

## Context Injection

```yaml
# 자동 주입되는 컨텍스트
inject:
  - file: "CLAUDE.md"
    purpose: "프로젝트 규칙"
  - file: ".collab/learnings.md"
    purpose: "팀 학습 기록"
  - file: ".collab/context.yaml"
    purpose: "이전 세션 컨텍스트"
```

## Session 초기화

```bash
# 세션 디렉토리 생성
SESSION_ID="collab_$(date +%Y%m%d_%H%M%S)"
mkdir -p ".collab/sessions/$SESSION_ID"
```

## Phase 1: Prompt Reflection

```markdown
## 프롬프트 성찰

### 원본 요청
$ARGUMENTS

### 분석
- 명시적 요구사항: [추출]
- 암묵적 요구사항: [추론]
- 성공 기준: [정의]
- 복잡도: [1-10]

### AI 할당 계획
- Researcher: [조사 범위]
- Architect: [설계 범위]
- Coder: [구현 범위]
- Runner: [검증 범위]
```

## Phase 2: Plan Mode (만족할 때까지)

### Researcher 시작
```
[RESEARCHER: Gemini 3 Pro High]

Task: $ARGUMENTS 관련 조사

조사 항목:
1. 기술 스택 검토
2. 모범 사례 탐색
3. 기존 코드 패턴 분석
4. 잠재적 문제점 식별

출력:
- findings.md
- recommendations.md
```

### Architect 설계
```
[ARCHITECT: Claude Opus 4.5]

Task: $ARGUMENTS 설계

입력: Researcher findings

설계 항목:
1. 아키텍처 결정
2. 컴포넌트 구조
3. 구현 스펙
4. 품질 기준

출력:
- architecture.md
- implementation_specs.md
- decisions.yaml
```

### Plan 검토
```
[PLAN REVIEW]

계획 만족 체크:
- [ ] 요구사항 충족 가능?
- [ ] 구현 스펙 명확?
- [ ] 위험 요소 식별됨?
- [ ] 테스트 전략 있음?

만족 → Phase 3 진행
불만족 → Researcher/Architect 재작업
```

## Phase 3: Auto-Accept Mode (1-shot)

### Coder 구현
```
[CODER: GPT 5.2 Codex]

Task: implementation_specs 기반 구현

모드: 1-shot (auto-accept)

입력:
- implementation_specs.md
- decisions.yaml
- style_guide (conductor/code_styleguides/)

출력:
- 생성된 코드 파일들
- 테스트 파일들
```

## Phase 4: Verification Loop

### Runner 검증
```
[RUNNER: Gemini 3 Flash]

검증 항목:
1. npm test
2. npm run lint
3. npm run type-check
4. Coverage ≥ 80%

결과:
- PASS → Phase 5
- FAIL → Coder 수정 (max 3회)
```

## Phase 5: Final Review

### Architect 리뷰
```
[ARCHITECT: Claude Opus 4.5]

리뷰 체크리스트:
- [ ] 설계 준수
- [ ] 코드 품질
- [ ] 보안 검토
- [ ] 성능 고려

결과:
- APPROVED → Phase 6
- REJECTED → Coder 수정
```

## Phase 6: Simplify (Optional)

```
[ARCHITECT: code-simplifier]

단순화 대상:
- 복잡한 함수
- 중복 코드
- 불필요한 추상화
```

## Phase 7: Final Reflection

```markdown
## 최종 성찰

### 달성도
- 요청 충족: [Y/N]
- 품질 점수: [1-10]

### 프로세스
- 총 반복: [N]회
- 실패/재시도: [N]회

### 학습 포인트
[.collab/learnings.md에 추가]
```

## 완료

```
=== COLLAB COMPLETE ===

Session: $SESSION_ID
Task: $ARGUMENTS
Status: SUCCESS

Artifacts:
- [파일 목록]

Learnings:
- [학습 포인트]

Next: /collab-ship (커밋/PR)
```
