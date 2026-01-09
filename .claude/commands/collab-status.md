---
name: collab-status
description: "4-AI 협업 현재 상태 확인"
arguments: []
---

# /collab-status - 협업 상태 확인

## 출력 형식

```
=== 4-AI COLLAB STATUS ===

Session: collab_20260110_073000
Started: 2026-01-10 07:30:00
Duration: 15m 30s

┌─────────────────────────────────────────────────────────────────┐
│                        PIPELINE STATUS                           │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   [✅] REFLECTION ──▶ [✅] RESEARCH ──▶ [✅] DESIGN             │
│                                              │                   │
│                                              ▼                   │
│   [⏳] REVIEW ◀──── [🔄] TESTING ◀──── [✅] CODING             │
│                                                                  │
│   Legend: ✅ Complete  🔄 In Progress  ⏳ Pending  ❌ Failed     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘

Current Phase: TESTING
Current Agent: Runner (Gemini 3 Flash)
Iteration: 2/3

┌─────────────────────────────────────────────────────────────────┐
│                        AGENT STATUS                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   Researcher (Gemini Pro)    ✅ Done    findings.md             │
│   Architect (Claude Opus)    ✅ Done    architecture.md         │
│   Coder (GPT Codex)         ✅ Done    5 files created          │
│   Runner (Gemini Flash)     🔄 Testing  2/5 tests pass          │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘

Recent Activity:
  [07:42:15] Runner: Test failed - AuthService.refreshToken
  [07:42:10] Coder: Fix applied - null check added
  [07:40:00] Runner: Test failed - AuthService.refreshToken
  [07:38:00] Coder: Implementation complete
  [07:35:00] Architect: Design approved

Decisions Made:
  [D001] JWT + Refresh Token 패턴 채택 (Architect)
  [D002] Passport.js로 OAuth 통합 (Architect)

Issues:
  [I001] refreshToken null 체크 누락 (Fixed)

Next Action:
  Runner가 테스트 재실행 중...
  예상 완료: 30초

Commands:
  /collab-status     - 상태 새로고침
  /collab-ship       - 완료 후 PR 생성
  /collab-abort      - 세션 중단
```

## 상태 체크 명령

```bash
# 컨텍스트 파일에서 상태 로드
cat .collab/sessions/*/state.yaml | tail -1

# 최근 히스토리
cat .collab/sessions/*/history.log | tail -10

# 현재 에이전트
cat .collab/sessions/*/current_agent.txt
```
