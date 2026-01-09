---
name: state-machine
description: "4-AI 협업 상태 관리 및 전이 시스템"
---

# State Machine

AI 협업의 상태 전이를 엄격하게 관리하는 시스템.

## State Definitions

```typescript
enum CollabState {
  IDLE = 'idle',
  
  // Phase 1: 성찰
  REFLECTING = 'reflecting',
  
  // Phase 2: 리서치
  RESEARCHING = 'researching',
  RESEARCH_REVIEW = 'research_review',
  
  // Phase 3: 설계
  DESIGNING = 'designing',
  DESIGN_REVIEW = 'design_review',
  
  // Phase 4: 구현
  CODING = 'coding',
  CODE_REVIEW = 'code_review',
  
  // Phase 5: 검증
  TESTING = 'testing',
  TEST_FIXING = 'test_fixing',
  
  // Phase 6: 최종 리뷰
  FINAL_REVIEW = 'final_review',
  
  // Phase 7: 성찰
  FINAL_REFLECTING = 'final_reflecting',
  
  // 완료/실패
  COMPLETE = 'complete',
  FAILED = 'failed',
  
  // 대기
  WAITING_USER = 'waiting_user',
  WAITING_APPROVAL = 'waiting_approval'
}
```

## State Transition Map

```
┌────────────────────────────────────────────────────────────────────────┐
│                         STATE TRANSITIONS                               │
├────────────────────────────────────────────────────────────────────────┤
│                                                                         │
│  IDLE ──[new_task]──▶ REFLECTING                                       │
│                            │                                            │
│                            │ [reflection_done]                          │
│                            ▼                                            │
│                       RESEARCHING ◀──────────────────┐                 │
│                            │                          │                 │
│                            │ [research_done]          │                 │
│                            ▼                          │                 │
│                    RESEARCH_REVIEW                    │                 │
│                       │       │                       │                 │
│      [review_pass]────┘       └────[review_fail]──────┘                │
│            │                                                            │
│            ▼                                                            │
│       DESIGNING ◀────────────────────────────────────┐                 │
│            │                                          │                 │
│            │ [design_done]                            │                 │
│            ▼                                          │                 │
│     DESIGN_REVIEW                                     │                 │
│        │       │                                      │                 │
│ [pass]─┘       └─[fail]───────────────────────────────┘                │
│   │                                                                     │
│   ▼                                                                     │
│ CODING ◀─────────────────────────────────────────────┐                 │
│   │                                                   │                 │
│   │ [code_done]                                       │                 │
│   ▼                                                   │                 │
│ TESTING                                               │                 │
│   │       │                                           │                 │
│   │       └─[test_fail]──▶ TEST_FIXING ──[fixed]─────┘                 │
│   │                              │                                      │
│   │ [test_pass]                  │ [max_retries]                       │
│   ▼                              ▼                                      │
│ CODE_REVIEW              WAITING_USER                                   │
│   │       │                      │                                      │
│   │       └─[fail]──▶ CODING     │ [user_fix]                          │
│   │                              │                                      │
│   │ [pass]                       ▼                                      │
│   ▼                         [continue/abort]                            │
│ FINAL_REVIEW                                                            │
│   │       │                                                             │
│   │       └─[concerns]──▶ CODING                                       │
│   │                                                                     │
│   │ [approved]                                                          │
│   ▼                                                                     │
│ FINAL_REFLECTING                                                        │
│   │                                                                     │
│   │ [reflection_done]                                                   │
│   ▼                                                                     │
│ COMPLETE                                                                │
│                                                                         │
└────────────────────────────────────────────────────────────────────────┘
```

## Transition Rules

```yaml
transitions:
  # IDLE → REFLECTING
  - from: IDLE
    to: REFLECTING
    trigger: "new_task"
    action: |
      1. Create new session
      2. Initialize context
      3. Start prompt reflection
    guard: "task_description != null"

  # REFLECTING → RESEARCHING  
  - from: REFLECTING
    to: RESEARCHING
    trigger: "reflection_done"
    action: |
      1. Save reflection results
      2. Inject meta-prompts
      3. Activate Researcher
    context_pass:
      - original_request
      - analyzed_requirements
      - success_criteria

  # RESEARCHING → RESEARCH_REVIEW
  - from: RESEARCHING
    to: RESEARCH_REVIEW
    trigger: "research_done"
    action: |
      1. Validate research completeness
      2. Check source reliability
    guard: "research.findings.length > 0"
    context_pass:
      - research_summary
      - recommendations
      - references

  # RESEARCH_REVIEW → DESIGNING (pass)
  - from: RESEARCH_REVIEW
    to: DESIGNING
    trigger: "review_pass"
    action: |
      1. Lock research decisions
      2. Activate Architect
    context_pass:
      - all_research_context
      - locked_decisions

  # RESEARCH_REVIEW → RESEARCHING (fail)
  - from: RESEARCH_REVIEW
    to: RESEARCHING
    trigger: "review_fail"
    action: |
      1. Log failure reason
      2. Increment retry counter
    guard: "retry_count < max_retries"
    context_pass:
      - failure_reason
      - missing_info

  # DESIGNING → DESIGN_REVIEW
  - from: DESIGNING
    to: DESIGN_REVIEW
    trigger: "design_done"
    action: |
      1. Validate design completeness
      2. Check architecture consistency
    context_pass:
      - architecture_docs
      - component_specs
      - decisions

  # DESIGN_REVIEW → CODING (pass)
  - from: DESIGN_REVIEW
    to: CODING
    trigger: "review_pass"
    action: |
      1. Lock design decisions
      2. Generate implementation specs
      3. Activate Coder
    context_pass:
      - implementation_specs
      - constraints
      - quality_expectations

  # CODING → TESTING
  - from: CODING
    to: TESTING
    trigger: "code_done"
    action: |
      1. Register created files
      2. Activate Runner
    context_pass:
      - files_created
      - files_modified
      - test_instructions
      - expected_behavior

  # TESTING → TEST_FIXING (fail)
  - from: TESTING
    to: TEST_FIXING
    trigger: "test_fail"
    action: |
      1. Analyze failure
      2. Generate fix instructions
      3. Re-activate Coder
    guard: "fix_retry_count < 3"
    context_pass:
      - test_failures
      - error_details
      - fix_suggestions

  # TEST_FIXING → TESTING (fixed)
  - from: TEST_FIXING
    to: TESTING
    trigger: "fixed"
    action: |
      1. Re-run tests
    context_pass:
      - fixed_files
      - fix_description

  # TESTING → CODE_REVIEW (pass)
  - from: TESTING
    to: CODE_REVIEW
    trigger: "test_pass"
    action: |
      1. Generate test report
      2. Activate Architect for review
    context_pass:
      - test_results
      - coverage_report
      - files_for_review

  # CODE_REVIEW → FINAL_REVIEW (pass)
  - from: CODE_REVIEW
    to: FINAL_REVIEW
    trigger: "review_pass"
    action: |
      1. Mark code as reviewed
      2. Prepare final check
    context_pass:
      - review_notes
      - approval_status

  # CODE_REVIEW → CODING (fail)
  - from: CODE_REVIEW
    to: CODING
    trigger: "review_fail"
    action: |
      1. Generate refactor instructions
      2. Re-activate Coder
    context_pass:
      - review_feedback
      - required_changes

  # FINAL_REVIEW → FINAL_REFLECTING
  - from: FINAL_REVIEW
    to: FINAL_REFLECTING
    trigger: "approved"
    action: |
      1. Generate final reflection
      2. Compile all artifacts
    context_pass:
      - all_artifacts
      - all_decisions
      - full_history

  # FINAL_REFLECTING → COMPLETE
  - from: FINAL_REFLECTING
    to: COMPLETE
    trigger: "reflection_done"
    action: |
      1. Generate final report
      2. Archive session
      3. Cleanup
```

## State Context Requirements

각 상태에서 필수로 존재해야 하는 컨텍스트:

```yaml
state_contexts:
  REFLECTING:
    required:
      - original_request
    generates:
      - analyzed_requirements
      - success_criteria
      - complexity_assessment

  RESEARCHING:
    required:
      - analyzed_requirements
    generates:
      - research_findings
      - recommendations
      - references

  DESIGNING:
    required:
      - research_findings
      - recommendations
    generates:
      - architecture_docs
      - component_specs
      - implementation_specs
      - decisions

  CODING:
    required:
      - implementation_specs
      - constraints
    generates:
      - files_created
      - files_modified
      - dependencies

  TESTING:
    required:
      - files_created
      - test_instructions
    generates:
      - test_results
      - coverage_report
      - lint_results

  CODE_REVIEW:
    required:
      - files_for_review
      - test_results
    generates:
      - review_notes
      - approval_status

  FINAL_REFLECTING:
    required:
      - all_artifacts
      - all_decisions
    generates:
      - final_report
      - lessons_learned
```

## State Guards

상태 전이 전 체크하는 조건:

```typescript
const stateGuards = {
  // 리서치 완료 조건
  canCompleteResearch: (ctx) => {
    return ctx.findings.length > 0 
        && ctx.sources.every(s => s.reliability >= 0.7);
  },
  
  // 설계 완료 조건
  canCompleteDesign: (ctx) => {
    return ctx.architecture != null
        && ctx.components.length > 0
        && ctx.decisions.length > 0;
  },
  
  // 코딩 완료 조건
  canCompleteCoding: (ctx) => {
    return ctx.files_created.length > 0
        && ctx.files_created.every(f => f.syntax_valid);
  },
  
  // 테스트 통과 조건
  canPassTests: (ctx) => {
    return ctx.test_results.failed === 0
        && ctx.coverage >= 80
        && ctx.lint_errors === 0;
  },
  
  // 최종 승인 조건
  canApprove: (ctx) => {
    return ctx.all_tests_pass
        && ctx.review_approved
        && ctx.security_checked
        && ctx.original_requirements_met;
  }
};
```

## State Persistence

```yaml
persistence:
  # 저장 위치
  location: ".collab/sessions/{session_id}/state.yaml"
  
  # 저장 내용
  schema:
    current_state: string
    previous_state: string
    transition_history: []
    context: {}
    guards_status: {}
    timestamp: datetime
    
  # 저장 시점
  save_on:
    - state_change
    - context_update
    - every_minute
    
  # 복구
  recovery:
    on_crash: "restore_from_last_checkpoint"
    on_timeout: "resume_from_current_state"
```

## Rollback Support

```yaml
rollback:
  # 지원되는 롤백
  allowed:
    - CODING → DESIGNING      # 설계 재검토
    - TESTING → CODING        # 코드 수정
    - CODE_REVIEW → CODING    # 리뷰 피드백 반영
    - FINAL_REVIEW → CODING   # 최종 수정
    
  # 금지된 롤백  
  forbidden:
    - COMPLETE → *            # 완료 후 롤백 불가
    - * → IDLE               # 처음부터 재시작은 새 세션
    
  # 롤백 시 컨텍스트 처리
  on_rollback:
    preserve:
      - decisions             # 결정은 유지
      - original_request      # 원본 요청 유지
    reset:
      - current_phase_output  # 현재 Phase 산출물
      - retry_count           # 재시도 횟수
```
