---
name: multi-ai-collab
description: "4-AI 협업 시스템. Claude Opus (Architect), Gemini Pro (Researcher), GPT Codex (Coder), Gemini Flash (Runner)가 유기적으로 협업. Keywords: multi-ai, collaboration, orchestration, architect, researcher, coder, runner."
context: fork
user-invocable: true
allowed-tools:
  - Bash(npm *)
  - Bash(git *)
  - Bash(*test*)
  - Bash(*lint*)
  - Read
  - Write
  - Edit
  - Glob
  - Grep
---

# MCP Servers 통합

## 개발 시 MCP 사용 전략

```yaml
mcp_usage:
  # 1. 복잡한 문제 → 순차적 사고
  sequential-thinking:
    when: "복잡한 로직, 버그 디버깅, 아키텍처 결정"
    how: "단계별로 사고 분해, 가설 검증, 대안 탐색"
    example: |
      문제: "인증 시스템이 간헐적으로 실패"
      → Step 1: 증상 분석
      → Step 2: 가설 수립 (세션 만료? 토큰 검증?)
      → Step 3: 각 가설 검증
      → Step 4: 근본 원인 식별
      → Step 5: 해결책 도출

  # 2. 라이브러리/API 문서 → Context7
  context7:
    when: "외부 라이브러리 사용, 최신 API 확인, 버전별 차이"
    how: "resolve-library-id → query-docs"
    example: |
      "Prisma 5.x 새 문법 확인" → context7 query
      "Next.js 15 App Router 변경점" → context7 query

  # 3. 세션 간 정보 유지 → Memory
  memory:
    when: "프로젝트 컨텍스트, 사용자 선호, 이전 결정 기억"
    how: "create_entities, create_relations, search_nodes"

  # 4. 파일 작업 → Filesystem
  filesystem:
    when: "파일 읽기/쓰기, 디렉토리 탐색"
    how: "read_file, write_file, list_directory"
```

## 개발 워크플로우 (MCP 통합)

```
┌─────────────────────────────────────────────────────────────────┐
│  1. 요청 분석                                                    │
│     └─ sequential-thinking으로 문제 분해                        │
├─────────────────────────────────────────────────────────────────┤
│  2. 조사 (Researcher)                                           │
│     └─ context7으로 최신 문서 조회                              │
│     └─ memory로 이전 결정 확인                                  │
├─────────────────────────────────────────────────────────────────┤
│  3. 설계 (Architect)                                            │
│     └─ sequential-thinking으로 아키텍처 결정                    │
├─────────────────────────────────────────────────────────────────┤
│  4. 구현 (Coder)                                                │
│     └─ context7으로 API 문법 확인                               │
│     └─ filesystem으로 파일 작업                                 │
├─────────────────────────────────────────────────────────────────┤
│  5. 검증 (Runner)                                               │
│     └─ 테스트 실행, 린트 검사                                   │
├─────────────────────────────────────────────────────────────────┤
│  6. 완료                                                        │
│     └─ memory에 학습 포인트 저장                                │
└─────────────────────────────────────────────────────────────────┘
```

---

# Claude Code 2.10 Features Applied

## Scoped Hooks (PreToolUse / PostToolUse / Stop)

```yaml
hooks:
  PreToolUse:
    scope: "multi-ai-collab"
    actions:
      - validate_context:
          description: "도구 사용 전 컨텍스트 유효성 검증"
          check:
            - session_id_exists
            - current_agent_set
            - handoff_context_present
          on_fail: "abort_with_context_error"
      
      - audit_log:
          description: "도구 사용 감사 로깅"
          log:
            - timestamp
            - agent
            - tool_name
            - parameters
          destination: ".collab/sessions/{session_id}/audit.log"
      
      - permission_check:
          description: "에이전트별 도구 권한 검증 (요금제 최적화)"
          rules:
            # Gemini Pro (Ultra) - 용량 많음, 빈번 호출 OK
            researcher: [Read, Glob, Grep, WebSearch, Task]
            # GPT 5.2 ($20) - 용량 적음, 최소 호출
            architect: [Read, Glob, Grep]  # Write/Edit 제거 - 리뷰만
            # Claude Opus (Max 20x) - 용량 많음, 빈번 호출 OK
            coder: [Read, Write, Edit, Bash(npm *), Bash(git *), Task]
            # Gemini Flash (Ultra) - 용량 많음, 빠름
            runner: [Read, Bash(*test*), Bash(*lint*), Bash(npm *)]

  PostToolUse:
    scope: "multi-ai-collab"
    actions:
      - save_context:
          description: "도구 사용 후 컨텍스트 자동 저장"
          save:
            - tool_output
            - state_changes
            - artifacts_created
          destination: ".collab/sessions/{session_id}/context.yaml"
      
      - format_code:
          description: "코드 파일 자동 포매팅 (Boris 방식)"
          trigger: "file_write"
          commands:
            - "prettier --write {file}"
            - "eslint --fix {file}"
          file_patterns: ["*.ts", "*.tsx", "*.js", "*.jsx"]
      
      - update_history:
          description: "히스토리 업데이트"
          append:
            phase: "{current_phase}"
            agent: "{current_agent}"
            tool: "{tool_name}"
            result: "{tool_result_summary}"
            timestamp: "{now}"

  Stop:
    scope: "multi-ai-collab"
    actions:
      - graceful_handoff:
          description: "중단 시 다음 에이전트에 핸드오프"
          on_stop:
            - save_current_state
            - generate_handoff_context
            - notify_next_agent
      
      - checkpoint_save:
          description: "체크포인트 저장 (재개 가능)"
          save:
            - full_context
            - pending_tasks
            - iteration_count
          destination: ".collab/sessions/{session_id}/checkpoint.yaml"
      
      - learning_capture:
          description: "중단 이유 학습 기록"
          if_error:
            - log_error_pattern
            - update_learnings_md
```

## Permission Resilience (권한 거부 후 계속 진행)

```yaml
permission_resilience:
  enabled: true
  
  on_permission_denied:
    strategy: "fallback_chain"
    
    fallback_actions:
      - try_alternative_tool:
          description: "대체 도구 시도"
          mappings:
            Write: [Edit, "manual_instruction"]
            Bash: ["suggest_command", "manual_instruction"]
            
      - simplify_request:
          description: "요청 단순화 후 재시도"
          max_simplifications: 2
          
      - delegate_to_human:
          description: "사용자에게 위임"
          message: "권한이 필요합니다. 다음을 실행해주세요: {command}"
          continue_after: true
          
      - skip_and_continue:
          description: "건너뛰고 계속 (비필수 작업)"
          applicable_when: "task.priority != 'critical'"
          log: true

  agent_specific_fallbacks:
    runner:
      on_test_permission_denied:
        - "suggest manual test command"
        - "provide test file paths for manual execution"
        - "continue with lint-only verification"
    
    coder:
      on_write_permission_denied:
        - "output code to clipboard"
        - "save to temp location"
        - "display code for manual copy"
```

## Rate Limit / 요금제 부족 자동 폴백

AI가 rate limit 또는 요금제 한도에 걸렸을 때 **자동으로 다른 AI로 전환**:

```yaml
rate_limit_fallback:
  enabled: true
  
  detection:
    signals:
      - "rate_limit_exceeded"
      - "quota_exhausted"
      - "429 Too Many Requests"
      - "insufficient_quota"
      - "billing_limit_reached"
    
  fallback_chain:
    # 각 역할별 대체 AI 우선순위
    coder:  # Claude (Max 20x) 막히면
      primary: "claude_opus"
      fallbacks:
        - "gemini_pro"      # 1순위: Gemini Pro (Ultra)
        - "gemini_flash"    # 2순위: Gemini Flash (Ultra, 빠름)
        - "gpt_5"           # 3순위: GPT (마지막 수단)
        - "manual_mode"     # 4순위: 사용자에게 코드 출력
    
    architect:  # GPT ($20) 막히면
      primary: "gpt_5"
      fallbacks:
        - "gemini_pro"      # 1순위: Gemini Pro
        - "claude_opus"     # 2순위: Claude (비용 높지만 가능)
        - "minimal_review"  # 3순위: 최소 린트 검사만
    
    researcher:  # Gemini Pro 막히면
      primary: "gemini_pro"
      fallbacks:
        - "gemini_flash"    # 1순위: Flash로 빠르게
        - "claude_opus"     # 2순위: Claude
        - "web_search_only" # 3순위: 웹 검색만
    
    runner:  # Gemini Flash 막히면
      primary: "gemini_flash"
      fallbacks:
        - "gemini_pro"      # 1순위: Pro로 대체
        - "local_test_only" # 2순위: 로컬 테스트만 실행
        - "skip_to_review"  # 3순위: 테스트 건너뛰고 리뷰로

  behavior:
    on_fallback_triggered:
      - log_event:
          message: "⚠️ {agent} rate limited, switching to {fallback}"
          destination: ".collab/sessions/{session_id}/fallback.log"
      
      - notify_user:
          message: |
            🔄 {primary_agent} 요금 한도 도달
            → {fallback_agent}로 자동 전환합니다
      
      - preserve_context:
          description: "컨텍스트 유지하며 전환"
          transfer:
            - current_task
            - progress
            - artifacts
      
      - adjust_expectations:
          description: "대체 AI 능력에 맞게 태스크 조정"
          rules:
            gemini_flash_as_coder: "복잡한 로직은 분할 처리"
            gpt_as_researcher: "조사 범위 축소"

  recovery:
    check_interval: "5m"  # 5분마다 원래 AI 복구 확인
    auto_switch_back: true
    on_recovery:
      - log: "{agent} 복구됨, 다음 태스크부터 사용"
      - continue_with_fallback: true  # 현재 진행 중인 건 폴백으로 완료

  manual_override:
    command: "/ai-switch {agent}"
    description: "수동으로 특정 AI로 전환"
```

### 폴백 시나리오 예시

```
[상황] Coder(Claude)가 rate limit 걸림

1. 시스템 감지: "Claude rate_limit_exceeded"
2. 로그: "⚠️ Claude 한도 도달, Gemini Pro로 전환"
3. 컨텍스트 전달: 현재 구현 중인 코드 + 진행상황
4. Gemini Pro가 Coder 역할 대행
5. 5분마다 Claude 복구 확인
6. Claude 복구 시 → 다음 태스크부터 Claude 사용

[상황] GPT(Architect) 요금제 소진

1. 시스템 감지: "GPT insufficient_quota"
2. 폴백: Gemini Pro가 Architect 대행
3. 또는: minimal_review 모드 (린트 검사만)
4. 사용자 알림: "GPT 한도 소진, 리뷰 간소화됨"
```

# Multi-AI Collaboration System

4개의 AI가 자동으로 개입하고 유기적으로 순환하는 협업 시스템.

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         USER REQUEST                             │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  PHASE 1: 프롬프트 성찰 (Prompt Reflection)                      │
│  ─────────────────────────────────────────                       │
│  • 요청 분석, 암묵적 요구사항 추출                                │
│  • "진짜 원하는 게 뭔가?" 파악                                   │
│  • 작업 복잡도 평가                                               │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  PHASE 2: 메타 프롬프트 주입 (Meta-Prompt Injection)             │
│  ─────────────────────────────────────────                       │
│  • 각 AI 역할별 시스템 프롬프트 생성                              │
│  • 컨텍스트, 제약조건, 품질 기준 주입                             │
│  • 핸드오프 프로토콜 설정                                         │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  PHASE 3: 계획 세분화 (Task Decomposition)                       │
│  ─────────────────────────────────────────                       │
│  • 큰 작업 → 원자적 태스크 분해                                   │
│  • 의존성 그래프 생성                                             │
│  • AI별 최적 할당                                                 │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  PHASE 4: 실행 (Execution with Auto-Rotation)                    │
│  ─────────────────────────────────────────                       │
│                                                                  │
│   ┌───────────┐    ┌───────────┐    ┌───────────┐    ┌─────────┐│
│   │ RESEARCHER│───▶│ ARCHITECT │───▶│   CODER   │───▶│ RUNNER  ││
│   │ Gemini Pro│    │  GPT 5.2  │    │Claude Opus│    │Gem Flash││
│   │  (Ultra)  │    │  ($20)    │    │ (Max 20x) │    │ (Ultra) ││
│   └───────────┘    └───────────┘    └───────────┘    └─────────┘│
│         │                │                │               │      │
│         │                │                │               │      │
│         ▼                ▼                ▼               ▼      │
│   [조사/분석]    [설계/리뷰]      [구현/수정]     [검증/테스트] │
│   (빈번 호출)    (최소 호출)     (매우 빈번)      (빈번 호출)   │
│                                                                  │
│   ◀──────────────── 실패 시 롤백 ─────────────────────────────▶ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  PHASE 5: 통합 & 검증 (Integration & Verification)               │
│  ─────────────────────────────────────────                       │
│  • 결과물 병합                                                    │
│  • 품질 게이트 체크                                               │
│  • Architect 최종 리뷰                                            │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│  PHASE 6: 최종 성찰 (Final Reflection)                           │
│  ─────────────────────────────────────────                       │
│  • "요청을 제대로 충족했나?"                                      │
│  • "놓친 게 없나?"                                                │
│  • "더 나은 방법이 있었나?"                                       │
│  • 학습 포인트 기록                                               │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
                     최종 결과물 + 성찰 리포트
```

## AI Agents (요금제 최적화 배치)

| Agent | Model | 요금제 | Role | Trigger |
|-------|-------|--------|------|---------|
| **Researcher** | Gemini 3 Pro High | Ultra (높은 할당량) | 조사, 분석, 문서화 | 새 작업 시작 시 |
| **Architect** | GPT 5.2 | $20/월 (제한적) | 설계, 리뷰, 의사결정 | 리서치 완료 후 (최소 호출) |
| **Coder** | Claude Opus 4.5 | Max 20x (높은 할당량) | 구현, 코드 생성, 수정 | 설계 완료 후 (빈번한 호출) |
| **Runner** | Gemini 3 Flash | Ultra (빠름+높은 할당량) | 테스트, 검증, 빠른 피드백 | 코드 완료 후 |

### 배치 근거
- **Claude (Max 20x)**: 용량 많음 → Coder (가장 많은 반복 호출)
- **Gemini Pro/Flash (Ultra)**: 용량 많음 → Researcher + Runner
- **GPT ($20/월)**: 용량 적음 → Architect (가끔 리뷰만, 최소 호출)

## Hook System (자동 개입)

```yaml
hooks:
  # 새 작업 시작
  on_new_task:
    trigger: "새로운 작업 요청 감지"
    action: "researcher.start()"
    inject:
      - prompt_reflection
      - meta_prompt_generation

  # 리서치 완료
  on_research_done:
    trigger: "Researcher 출력 완료"
    condition: "research.status == 'complete'"
    action: "architect.start(research.context)"
    inject:
      - task_decomposition

  # 설계 완료
  on_design_done:
    trigger: "Architect 설계 완료"
    condition: "design.status == 'complete'"
    action: "coder.start(design.specs)"

  # 코드 완료
  on_code_done:
    trigger: "Coder 구현 완료"
    condition: "code.status == 'complete'"
    action: "runner.verify(code.files)"

  # 테스트 실패
  on_test_fail:
    trigger: "Runner 테스트 실패"
    condition: "test.status == 'fail'"
    action: "coder.fix(test.errors)"
    max_retries: 3
    fallback: "architect.review()"

  # 테스트 통과
  on_test_pass:
    trigger: "Runner 테스트 통과"
    condition: "test.status == 'pass'"
    action: "architect.review(code.files)"

  # 리뷰 실패
  on_review_fail:
    trigger: "Architect 리뷰 실패"
    condition: "review.approved == false"
    action: "coder.refactor(review.feedback)"

  # 리뷰 통과
  on_review_pass:
    trigger: "Architect 리뷰 통과"
    condition: "review.approved == true"
    action: "orchestrator.finalize()"
    inject:
      - final_reflection

  # 최종 완료
  on_complete:
    trigger: "모든 Phase 완료"
    action: "generate_reflection_report()"
```

## State Machine

```
                    ┌─────────────┐
                    │    IDLE     │
                    └──────┬──────┘
                           │ on_new_task
                           ▼
                    ┌─────────────┐
              ┌────▶│ RESEARCHING │
              │     └──────┬──────┘
              │            │ on_research_done
              │            ▼
              │     ┌─────────────┐
              │     │  DESIGNING  │
              │     └──────┬──────┘
              │            │ on_design_done
              │            ▼
              │     ┌─────────────┐
      retry   │     │   CODING    │◀─────────┐
      (fix)   │     └──────┬──────┘          │
              │            │ on_code_done    │ on_test_fail
              │            ▼                 │ on_review_fail
              │     ┌─────────────┐          │
              │     │   TESTING   │──────────┘
              │     └──────┬──────┘
              │            │ on_test_pass
              │            ▼
              │     ┌─────────────┐
              │     │  REVIEWING  │──────────┐
              │     └──────┬──────┘          │
              │            │ on_review_pass  │ on_review_fail
              │            ▼                 │
              │     ┌─────────────┐          │
              │     │ REFLECTING  │          │
              │     └──────┬──────┘          │
              │            │ on_complete     │
              │            ▼                 │
              │     ┌─────────────┐          │
              └─────│  COMPLETE   │◀─────────┘
                    └─────────────┘
```

## Handoff Protocol

각 AI 간 핸드오프 시 전달되는 컨텍스트:

```yaml
handoff:
  from: string           # 이전 AI
  to: string             # 다음 AI
  context:
    task_id: string      # 작업 ID
    phase: string        # 현재 Phase
    summary: string      # 작업 요약
    artifacts: []        # 생성된 산출물
    issues: []           # 발견된 문제
    recommendations: []  # 권장사항
  state:
    iteration: number    # 현재 반복 횟수
    max_iterations: number
    failures: []         # 실패 기록
```

## Reflection Templates

### 1. Prompt Reflection (시작 시)

```markdown
## 요청 분석
- 명시적 요구사항: [...]
- 암묵적 요구사항: [...]
- 성공 기준: [...]

## 복잡도 평가
- 예상 난이도: [1-10]
- 필요 AI: [...]
- 예상 반복 횟수: [...]
```

### 2. Final Reflection (완료 시)

```markdown
## 달성도 평가
- 요청 충족: [Y/N]
- 품질 점수: [1-10]
- 누락 사항: [...]

## 프로세스 평가
- 총 반복 횟수: [N]
- 실패/재시도: [N]
- 병목 구간: [...]

## 학습 포인트
- 잘된 점: [...]
- 개선점: [...]
- 다음에 적용할 것: [...]
```

## Commands

```bash
# 4-AI 협업 시작
/collab "작업 설명"

# 특정 AI만 호출
/collab --agent=architect "설계 요청"
/collab --agent=researcher "조사 요청"
/collab --agent=coder "구현 요청"
/collab --agent=runner "검증 요청"

# 상태 확인
/collab-status

# 수동 핸드오프
/collab-handoff --from=coder --to=architect

# 롤백
/collab-revert --to=designing
```

## Quality Gates

각 Phase 완료 전 체크:

| Phase | Gate |
|-------|------|
| Research | 출처 신뢰성, 정보 완전성 |
| Design | 아키텍처 일관성, 확장성 |
| Code | 테스트 통과, 린트 통과 |
| Test | 커버리지 ≥80%, 성능 기준 |
| Review | 코드 품질, 보안 검사 |

## Error Handling

```yaml
error_handling:
  max_retries: 3
  
  on_agent_timeout:
    action: "retry_with_simpler_prompt"
    fallback: "escalate_to_user"
  
  on_infinite_loop:
    detection: "same_error_3_times"
    action: "break_loop"
    fallback: "architect.diagnose()"
  
  on_quality_gate_fail:
    action: "rollback_to_previous_phase"
    notify: "user"
```

## Usage Example

```
User: "사용자 인증 시스템 만들어줘"

[HOOK: on_new_task] → Researcher 개입 (Gemini Pro - Ultra)
Researcher: JWT vs Session 비교, OAuth 라이브러리 조사...

[HOOK: on_research_done] → Architect 개입 (GPT 5.2 - $20, 최소 호출)
Architect: JWT + Passport.js 채택, 컴포넌트 설계 (간결하게)...

[HOOK: on_design_done] → Coder 개입 (Claude Opus - Max 20x, 빈번 OK)
Coder: AuthService, AuthMiddleware 구현...

[HOOK: on_code_done] → Runner 개입 (Gemini Flash - Ultra, 빠름)
Runner: 테스트 실행... 1 FAIL

[HOOK: on_test_fail] → Coder 다시 개입 (Claude - 반복 호출 OK)
Coder: null check 추가...

[HOOK: on_code_done] → Runner 개입 (Gemini Flash)
Runner: 테스트 실행... ALL PASS

[HOOK: on_test_pass] → Architect 리뷰 개입 (GPT - 최소 호출, 리뷰만)
Architect: 코드 리뷰... APPROVED (간단한 승인만)

[HOOK: on_review_pass] → 완료
Orchestrator: 최종 성찰 리포트 생성...

=== COMPLETE ===

### 비용 최적화 포인트
- Coder(Claude)가 반복 수정해도 Max 20x로 여유
- Architect(GPT)는 설계 1회 + 최종 리뷰 1회 = 최소 2회 호출
- Runner(Gemini Flash)는 빠르고 용량 많아서 여러 번 OK
```

## Forked Context (context: fork)

각 하위 에이전트가 **격리된 컨텍스트**에서 실행됩니다:

```yaml
context_isolation:
  mode: "fork"
  
  benefits:
    - "메인 에이전트 상태 오염 방지"
    - "각 AI 독립적 실행"
    - "실패해도 다른 AI에 영향 없음"
    - "안전한 실험 가능"
  
  shared_data:
    - ".collab/sessions/{session_id}/context.yaml"
    - ".collab/learnings.md"
    - "CLAUDE.md"
  
  isolated_per_agent:
    - "working_memory"
    - "tool_results"
    - "intermediate_outputs"
  
  merge_on_handoff:
    - "artifacts"
    - "decisions"
    - "state_changes"
```

## Wildcard Tool Permissions

```yaml
wildcard_permissions:
  patterns:
    - "Bash(npm *)": "모든 npm 명령 허용"
    - "Bash(git *)": "모든 git 명령 허용"
    - "Bash(*test*)": "테스트 관련 명령 허용"
    - "Bash(*lint*)": "린트 관련 명령 허용"
    - "Bash(*-h*)": "도움말 명령 허용"
  
  agent_specific:
    researcher:
      allowed:
        - "Bash(curl *)"
        - "Bash(wget *)"
      denied:
        - "Bash(rm *)"
        - "Bash(sudo *)"
    
    coder:
      allowed:
        - "Bash(npm *)"
        - "Bash(npx *)"
        - "Bash(git *)"
      denied:
        - "Bash(rm -rf *)"
        - "Bash(sudo *)"
    
    runner:
      allowed:
        - "Bash(npm test*)"
        - "Bash(npm run *)"
        - "Bash(*lint*)"
      denied:
        - "Bash(npm publish*)"
        - "Bash(git push*)"
```

## Real-time Skill Progress Indicator

```yaml
progress_indicator:
  enabled: true
  
  display:
    current_phase: true
    current_agent: true
    tool_in_use: true
    elapsed_time: true
    iteration_count: true
  
  format: |
    ═══════════════════════════════════════
    🤖 4-AI 협업 진행 중
    ───────────────────────────────────────
    Phase: {phase} | Agent: {agent}
    Tool: {tool} | Time: {elapsed}
    Iteration: {iteration}/{max_iterations}
    ═══════════════════════════════════════
```

## Auto-Reload Support

```yaml
auto_reload:
  enabled: true
  watch_paths:
    - ".claude/skills/multi-ai-collab/"
    - ".claude/commands/개발*.md"
    - ".collab/learnings.md"
  
  on_change:
    - "reload_skill_definition"
    - "update_agent_prompts"
    - "notify_user"
  
  hot_reload:
    - "learnings.md"
    - "context.yaml"
  
  requires_restart:
    - "SKILL.md frontmatter changes"
```
