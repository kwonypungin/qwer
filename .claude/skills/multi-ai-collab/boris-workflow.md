---
name: boris-workflow
description: "Claude Code 창시자 Boris Cherny의 프로덕션 워크플로우 통합"
source: "https://x.com/bcherny"
---

# Boris Cherny Workflow Integration

Claude Code 창시자의 실제 작업 방식을 4-AI 협업 시스템에 통합.

## Core Principles (Boris)

### 1. 병렬 실행 (Parallel Execution)

```
┌─────────────────────────────────────────────────────────────────┐
│                    PARALLEL AI SESSIONS                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   LOCAL (Terminal)              WEB (claude.ai/code)            │
│   ┌─────┐ ┌─────┐ ┌─────┐     ┌─────┐ ┌─────┐ ┌─────┐          │
│   │ AI-1│ │ AI-2│ │ AI-3│     │ AI-4│ │ AI-5│ │ AI-6│          │
│   │Rsrch│ │Archt│ │Coder│     │Runnr│ │Revw │ │Misc │          │
│   └─────┘ └─────┘ └─────┘     └─────┘ └─────┘ └─────┘          │
│                                                                  │
│   Tab 1-3: Deep Work            Tab 4-6: Quick Tasks            │
│   (로컬에서 집중 작업)           (웹에서 빠른 검증)               │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘

우리 시스템 매핑:
- Tab 1: Researcher (Gemini Pro)     - 조사/분석
- Tab 2: Architect (Claude Opus)     - 설계/리뷰  
- Tab 3: Coder (GPT Codex)          - 구현
- Tab 4: Runner (Gemini Flash)      - 검증
```

### 2. Plan Mode First (계획 우선)

Boris 방식:
> "대부분의 세션을 Plan 모드로 시작해 계획을 충분히 다듬은 후, 
> auto-accept 모드로 전환해 한 번에 완성"

```yaml
# 우리 시스템에 적용
workflow:
  phase_1_plan:
    mode: "plan"
    duration: "until_satisfied"
    activities:
      - Researcher: 정보 수집
      - Architect: 설계 초안
      - iterate: "계획 만족할 때까지"
    
  phase_2_execute:
    mode: "auto-accept"
    trigger: "plan_approved"
    activities:
      - Coder: 1-shot 구현
      - Runner: 자동 검증
    
  quality_multiplier: "2-3x"  # Boris 검증
```

### 3. CLAUDE.md 팀 지식 축적

Boris 방식:
> "Claude가 잘못된 행동을 할 때마다 CLAUDE.md에 추가해 다음에 같은 실수 방지"

```yaml
# 우리 시스템: 협업 학습 기록
learning_accumulation:
  location: ".collab/learnings.md"
  
  triggers:
    - on_ai_mistake         # AI 실수 시
    - on_retry              # 재시도 시
    - on_manual_correction  # 수동 수정 시
    - on_session_end        # 세션 종료 시
    
  format: |
    ## [{timestamp}] {agent} - {category}
    
    ### 상황
    {situation}
    
    ### 잘못된 행동
    {wrong_behavior}
    
    ### 올바른 행동
    {correct_behavior}
    
    ### 방지 규칙
    {prevention_rule}
```

### 4. 검증 피드백 루프 (가장 중요!)

Boris 방식:
> "Claude에게 작업을 검증할 방법 제공 → 최종 결과물 품질 2~3배 향상"

```yaml
# 우리 시스템: 자동 검증 루프
verification_loop:
  # Runner가 담당
  agent: "gemini-flash-runner"
  
  methods:
    # 1. 테스트 실행
    test_suite:
      command: "npm test"
      coverage_threshold: 80
      
    # 2. 린트/타입 체크
    static_analysis:
      commands:
        - "npm run lint"
        - "npm run type-check"
        
    # 3. 브라우저 테스트 (해당 시)
    browser_test:
      tool: "playwright"
      scenarios: []
      
    # 4. 시뮬레이터 (모바일)
    simulator_test:
      enabled: false
      
  feedback_to:
    - on_fail: "coder"      # 실패 → Coder에게
    - on_pass: "architect"  # 성공 → Architect 리뷰

  quality_boost: "2-3x"  # Boris 검증
```

### 5. 슬래시 커맨드 자동화

Boris 방식:
> "하루에 여러 번 수행하는 워크플로우마다 슬래시 커맨드 사용"

```yaml
# 우리 시스템: 협업 커맨드
commands:
  # 협업 시작
  /collab:
    description: "4-AI 협업 시작"
    template: |
      $TASK
      
      [AUTO-INJECT]
      - Context from .collab/context.yaml
      - Learnings from .collab/learnings.md
      - Current state from .collab/state.yaml

  # 빠른 커밋-푸시-PR (Boris의 /commit-push-pr)
  /collab-ship:
    description: "검증 후 자동 배포"
    steps:
      - runner: verify_all
      - architect: final_review
      - git: commit, push, pr
      
  # 코드 단순화 (Boris의 code-simplifier)
  /collab-simplify:
    description: "Architect가 코드 단순화"
    agent: "claude-opus-architect"
    focus: "complexity_reduction"
```

### 6. PostToolUse 훅 (자동 포매팅)

Boris 방식:
> "PostToolUse 훅으로 코드 포매팅 처리, Claude가 나머지 10% 처리"

```yaml
# 우리 시스템: 자동 훅
hooks:
  PostToolUse:
    # Coder 작업 후 자동 포매팅
    on_file_write:
      - prettier: "**/*.{ts,tsx,js,jsx}"
      - eslint: "--fix"
      
    # Runner 테스트 후 자동 정리
    on_test_complete:
      - cleanup: "temp files"
      - report: "generate"
      
  PostAgentComplete:
    # 각 AI 완료 후
    - save_context: true
    - update_state: true
    - log_learnings: true
```

### 7. 서브에이전트 활용

Boris 방식:
> "code-simplifier, verify-app 등 서브에이전트 정기적으로 사용"

```yaml
# 우리 시스템: AI별 서브에이전트
sub_agents:
  researcher:
    - fact-checker        # 정보 검증
    - source-finder       # 출처 탐색
    
  architect:
    - code-simplifier     # 코드 단순화 (Boris)
    - pattern-matcher     # 패턴 일치 검사
    - security-reviewer   # 보안 검토
    
  coder:
    - test-generator      # 테스트 자동 생성
    - doc-generator       # 문서 자동 생성
    
  runner:
    - verify-app          # E2E 검증 (Boris)
    - performance-check   # 성능 검사
```

## Integration with Our System

### Modified State Machine (Boris 통합)

```
                    ┌─────────────┐
                    │    IDLE     │
                    └──────┬──────┘
                           │ /collab "task"
                           ▼
═══════════════════════════════════════════════════════════
                    PLAN MODE (Boris)
                    "계획 만족할 때까지"
═══════════════════════════════════════════════════════════
                           │
                    ┌──────▼──────┐
              ┌────▶│ RESEARCHING │◀───┐
              │     └──────┬──────┘    │
              │            │           │ refine
              │            ▼           │
              │     ┌─────────────┐    │
              │     │  DESIGNING  │────┘
              │     └──────┬──────┘
              │            │
              │     [plan_satisfied?]
              │       │         │
              │      NO        YES
              │       │         │
              └───────┘         ▼
═══════════════════════════════════════════════════════════
                    AUTO-ACCEPT MODE (Boris)
                    "1-shot 완성"
═══════════════════════════════════════════════════════════
                           │
                    ┌──────▼──────┐
                    │   CODING    │ ← 1-shot implementation
                    └──────┬──────┘
                           │
                    ┌──────▼──────┐
                    │   TESTING   │ ← 자동 검증 루프
                    └──────┬──────┘
                      │         │
                   PASS       FAIL
                     │         │
                     │    ┌────▼────┐
                     │    │  FIXING │──→ retry (max 3)
                     │    └─────────┘
                     │
                    ┌▼────────────┐
                    │   REVIEW    │ ← Architect 최종
                    └──────┬──────┘
                           │
                    ┌──────▼──────┐
                    │  SIMPLIFY   │ ← code-simplifier (Boris)
                    └──────┬──────┘
                           │
                    ┌──────▼──────┐
                    │  COMPLETE   │
                    └─────────────┘
                           │
                    [LEARNING ACCUMULATION]
                    .collab/learnings.md 업데이트
```

### Context Injection (Boris 강화)

```yaml
# 모든 AI 호출 시 주입
context_injection:
  # 1. 프로젝트 지식 (CLAUDE.md 역할)
  project_knowledge:
    source: "CLAUDE.md"
    inject: "always"
    
  # 2. 팀 학습 기록 (Boris의 축적 학습)
  team_learnings:
    source: ".collab/learnings.md"
    inject: "always"
    filter: "relevant_to_current_task"
    
  # 3. 이전 결정사항
  decisions:
    source: ".collab/decisions.yaml"
    inject: "always"
    immutable: true
    
  # 4. 현재 상태
  current_state:
    source: ".collab/state.yaml"
    inject: "always"
    
  # 5. 관련 슬래시 커맨드
  available_commands:
    source: ".claude/commands/"
    inject: "on_demand"
```

### Quality Multiplier (2-3x)

Boris가 강조한 품질 향상 요소:

```yaml
quality_multipliers:
  # 1. 검증 루프 = 2-3x
  verification_loop:
    impact: "2-3x quality"
    implementation: "Runner auto-verify"
    
  # 2. Plan Mode = 1-shot 성공률 증가
  plan_mode:
    impact: "higher 1-shot success"
    implementation: "Researcher + Architect iterate"
    
  # 3. 학습 축적 = 실수 감소
  learning_accumulation:
    impact: "reduced repeated mistakes"
    implementation: "learnings.md injection"
    
  # 4. 코드 단순화 = 유지보수성
  code_simplification:
    impact: "maintainability"
    implementation: "Architect sub-agent"
```

## Commands Added

```bash
# Boris 스타일 명령어
/collab "task"              # 4-AI 협업 시작 (Plan → Auto-accept)
/collab-plan "task"         # Plan Mode만 (계획만 수립)
/collab-execute             # Auto-accept Mode (계획 실행)
/collab-simplify            # 코드 단순화 (code-simplifier)
/collab-verify              # 전체 검증 (verify-app)
/collab-ship                # 검증 + 커밋 + PR
/collab-learn "lesson"      # 학습 기록 추가
/collab-status              # 현재 상태 확인
```

## Anti-Patterns (Boris 경고)

```yaml
anti_patterns:
  # 1. 계획 없이 바로 코딩
  - name: "skip_plan"
    description: "Plan Mode 건너뛰기"
    consequence: "낮은 1-shot 성공률, 많은 재작업"
    
  # 2. 검증 루프 없음
  - name: "no_verification"
    description: "Runner 검증 생략"
    consequence: "품질 2-3x 저하"
    
  # 3. 학습 미기록
  - name: "no_learning"
    description: "실수 기록 안함"
    consequence: "같은 실수 반복"
    
  # 4. 병렬 실행 미활용
  - name: "sequential_only"
    description: "순차 실행만"
    consequence: "처리량 저하"
```
