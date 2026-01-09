---
name: context-manager
description: "4-AI 협업 시 컨텍스트 유지 및 전달 시스템"
---

# Context Manager

AI 간 핸드오프 시 컨텍스트 손실 방지 및 누적 학습 시스템.

## Context Structure

```yaml
# .collab/session/<session_id>/context.yaml
session:
  id: "collab_20260110_073000"
  started_at: "2026-01-10T07:30:00Z"
  task: "사용자 인증 시스템 구현"
  status: "in_progress"

# 누적 컨텍스트 (모든 AI가 공유)
shared_context:
  # 원본 요청
  original_request:
    raw: "사용자 인증 시스템 만들어줘"
    analyzed:
      explicit: ["인증 시스템", "사용자"]
      implicit: ["보안", "JWT/Session", "로그인/로그아웃"]
      success_criteria: ["로그인 가능", "보안 취약점 없음"]

  # 프로젝트 컨텍스트
  project:
    language: "TypeScript"
    framework: "Express.js"
    database: "PostgreSQL"
    style_guide: "conductor/code_styleguides/"
    existing_patterns: []

  # 결정 사항 (변경 불가)
  decisions:
    - id: "D001"
      by: "architect"
      decision: "JWT + Refresh Token 패턴 채택"
      rationale: "Stateless, 확장성 우수"
      timestamp: "2026-01-10T07:32:00Z"

  # 산출물 누적
  artifacts:
    research:
      - type: "comparison"
        content: "JWT vs Session 비교 분석"
        source: "researcher"
    design:
      - type: "architecture"
        content: "컴포넌트 구조도"
        source: "architect"
    code:
      - type: "file"
        path: "src/services/auth.service.ts"
        source: "coder"
    tests:
      - type: "result"
        passed: 5
        failed: 0
        source: "runner"

# AI별 개별 컨텍스트
agent_contexts:
  researcher:
    findings: []
    sources: []
    
  architect:
    design_docs: []
    review_notes: []
    
  coder:
    files_created: []
    files_modified: []
    
  runner:
    test_results: []
    lint_results: []

# 히스토리 (전체 흐름 추적)
history:
  - phase: "reflection"
    agent: "orchestrator"
    action: "prompt_analysis"
    timestamp: "2026-01-10T07:30:00Z"
    summary: "인증 시스템 요청 분석 완료"
    
  - phase: "research"
    agent: "researcher"
    action: "investigate"
    timestamp: "2026-01-10T07:31:00Z"
    summary: "JWT vs Session 비교, Passport.js 조사"
    output_ref: "artifacts.research[0]"
    
  - phase: "design"
    agent: "architect"  
    action: "design"
    timestamp: "2026-01-10T07:32:00Z"
    summary: "JWT 채택, 컴포넌트 설계"
    output_ref: "artifacts.design[0]"
    decision_ref: "decisions[0]"

# 현재 상태
current:
  phase: "coding"
  agent: "coder"
  iteration: 1
  waiting_for: null
  blockers: []
```

## Context Injection Protocol

각 AI 호출 시 주입되는 컨텍스트:

```markdown
## [CONTEXT INJECTION - DO NOT IGNORE]

### Session Info
- Session ID: {session.id}
- Current Phase: {current.phase}
- Iteration: {current.iteration}

### Original Task
{shared_context.original_request.raw}

### Analyzed Requirements
- Explicit: {shared_context.original_request.analyzed.explicit}
- Implicit: {shared_context.original_request.analyzed.implicit}
- Success Criteria: {shared_context.original_request.analyzed.success_criteria}

### Decisions Made (MUST FOLLOW)
{for decision in shared_context.decisions}
- [{decision.id}] {decision.decision}
  - Rationale: {decision.rationale}
  - By: {decision.by}
{endfor}

### Previous Work Summary
{for entry in history[-5:]}
- [{entry.phase}] {entry.agent}: {entry.summary}
{endfor}

### Your Task
{current_task_description}

### Handoff Requirements
After completion, provide:
1. Summary of what you did
2. Key outputs/artifacts
3. Context for next agent
4. Any blockers or concerns
```

## Context Passing Between Agents

### Researcher → Architect

```yaml
handoff_context:
  from: "researcher"
  to: "architect"
  
  research_summary:
    findings: "JWT가 세션보다 확장성 우수, Passport.js가 가장 성숙한 라이브러리"
    recommendations:
      - "JWT + Refresh Token 패턴 권장"
      - "Passport.js로 OAuth 통합"
    references:
      - url: "https://jwt.io/introduction"
        relevance: "JWT 표준 스펙"
      - url: "https://www.passportjs.org/"
        relevance: "공식 문서"
    
  for_architect:
    design_constraints:
      - "토큰 만료: Access 15분, Refresh 7일"
      - "Refresh Token Rotation 필수"
    security_notes:
      - "HttpOnly 쿠키로 토큰 저장 권장"
      - "CSRF 방지 필요"
```

### Architect → Coder

```yaml
handoff_context:
  from: "architect"
  to: "coder"
  
  design_summary:
    architecture: "3-Layer (Controller → Service → Repository)"
    components:
      - name: "AuthService"
        responsibility: "토큰 생성/검증/갱신"
        methods: ["generateTokens", "verifyToken", "refreshTokens"]
      - name: "AuthMiddleware"
        responsibility: "라우트 보호"
        methods: ["authenticate", "authorize"]
        
  implementation_specs:
    files_to_create:
      - path: "src/services/auth.service.ts"
        template: |
          export class AuthService {
            generateTokens(user: User): TokenPair { ... }
            verifyToken(token: string): TokenPayload { ... }
            refreshTokens(refreshToken: string): TokenPair { ... }
          }
      - path: "src/middleware/auth.middleware.ts"
        template: |
          export const authenticate = async (req, res, next) => { ... }
          
  constraints:
    - "MUST use dependency injection (tsyringe)"
    - "MUST NOT hardcode secrets"
    - "MUST handle token expiration gracefully"
    
  quality_expectations:
    - "100% TypeScript, no any"
    - "JSDoc for public methods"
    - "Error handling with custom exceptions"
```

### Coder → Runner

```yaml
handoff_context:
  from: "coder"
  to: "runner"
  
  code_summary:
    files_created:
      - "src/services/auth.service.ts"
      - "src/middleware/auth.middleware.ts"
      - "src/types/auth.types.ts"
    files_modified:
      - "src/services/index.ts"
      
  verification_instructions:
    test_command: "npm test -- --grep 'Auth'"
    lint_command: "npm run lint -- src/services/auth.service.ts"
    type_check: "npm run type-check"
    
  expected_behavior:
    - "generateTokens: 유효한 JWT 쌍 반환"
    - "verifyToken: 유효 토큰 → payload, 무효 토큰 → throw"
    - "refreshTokens: 유효한 refresh → 새 토큰 쌍"
    
  edge_cases_to_test:
    - "만료된 토큰"
    - "변조된 토큰"
    - "존재하지 않는 사용자"
```

### Runner → (Coder or Architect)

```yaml
# 실패 시 → Coder
handoff_context:
  from: "runner"
  to: "coder"
  
  test_results:
    passed: 4
    failed: 1
    
  failures:
    - test: "AuthService.refreshTokens should throw for invalid user"
      error: "TypeError: Cannot read property 'id' of null"
      location: "auth.service.ts:28"
      
  fix_instructions:
    - file: "src/services/auth.service.ts"
      line: 28
      issue: "user null 체크 누락"
      suggested_fix: |
        if (!user) {
          throw new UnauthorizedError('Invalid refresh token');
        }

---
# 성공 시 → Architect
handoff_context:
  from: "runner"
  to: "architect"
  
  verification_results:
    tests:
      passed: 5
      failed: 0
      coverage: 87%
    lint:
      errors: 0
      warnings: 1
    type_check:
      errors: 0
      
  ready_for_review:
    files:
      - "src/services/auth.service.ts"
      - "src/middleware/auth.middleware.ts"
    
  notes:
    - "Warning: unused import 'Logger' - 제거 권장"
```

## Context Persistence

### 저장 위치

```
.collab/
├── sessions/
│   └── collab_20260110_073000/
│       ├── context.yaml          # 전체 컨텍스트
│       ├── history.log           # 상세 히스토리
│       ├── artifacts/            # 산출물
│       │   ├── research/
│       │   ├── design/
│       │   └── code/
│       └── handoffs/             # 핸드오프 기록
│           ├── 001_researcher_to_architect.yaml
│           ├── 002_architect_to_coder.yaml
│           └── 003_coder_to_runner.yaml
└── templates/
    └── context_injection.md      # 주입 템플릿
```

### 자동 저장 시점

```yaml
auto_save:
  - on_phase_change      # Phase 전환 시
  - on_handoff           # AI 핸드오프 시
  - on_decision          # 주요 결정 시
  - on_artifact_create   # 산출물 생성 시
  - every_5_minutes      # 주기적 백업
```

## Context Recovery

세션 중단 후 재개 시:

```markdown
## [SESSION RECOVERY]

Previous session detected: collab_20260110_073000
Last state:
- Phase: coding
- Agent: coder
- Last action: "AuthService 구현 중"
- Time: 5 minutes ago

Resume from this point? [Y/n]

If resumed, the following context will be injected:
- All previous decisions (3)
- All artifacts (5)
- Full history (12 entries)
```

## Anti-Context-Loss Rules

```yaml
rules:
  # 컨텍스트 손실 방지
  - name: "mandatory_context_check"
    description: "모든 AI는 응답 전 컨텍스트 확인 필수"
    enforcement: |
      Before responding, verify:
      1. Session ID matches
      2. Previous decisions are acknowledged
      3. Handoff context is received

  # 결정 무시 방지
  - name: "decision_immutability"
    description: "이전 AI의 결정은 변경 불가"
    enforcement: |
      Decisions by previous agents are IMMUTABLE.
      If you disagree, flag it but DO NOT override.

  # 암묵적 가정 방지
  - name: "explicit_assumptions"
    description: "모든 가정은 명시적으로 기록"
    enforcement: |
      Any assumption you make MUST be logged.
      Format: [ASSUMPTION] {your assumption}

  # 컨텍스트 누락 감지
  - name: "context_completeness_check"
    description: "필수 컨텍스트 누락 시 에러"
    enforcement: |
      Required context fields:
      - original_request
      - decisions (if any)
      - previous_agent_output
      
      If missing: STOP and request context refresh
```
