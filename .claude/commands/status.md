# /conductor-status

현재 Conductor 진행 상황을 확인합니다.

## 출력 정보

### 1. 전체 진행률

```
📊 Overall Progress
━━━━━━━━━━━━━━━━━━━━ 45%

Active Tracks: 2
Completed: 3
Total Tasks: 24
```

### 2. 활성 트랙 상태

```
🏃 Active Track: user_auth_20260110

Phase 2 of 4: API Integration
━━━━━━━━━━━━━━━━━━ 50%

Current Task:
🟢 GREEN: Implement login endpoint

Completed:
✅ 🔴 RED: Add failing tests for login
```

### 3. 다음 작업

```
📋 Next Steps:
1. 🟢 Complete current GREEN task
2. 🔵 Refactor authentication logic
3. ✋ Pass Quality Gate
4. → Move to Phase 3
```

### 4. Quality Gate 상태

```
✋ Quality Gate Status:
✅ Coverage: 82% (target: 80%)
✅ Tests: 45/45 passing
✅ Lint: No errors
⚠️ Security: 1 low severity issue
```

## 상세 옵션

```
/conductor-status                 # 요약 보기
/conductor-status --verbose       # 상세 정보
/conductor-status --track <id>    # 특정 트랙
/conductor-status --json          # JSON 출력
```

## 트랙 상태 아이콘

| 아이콘 | 상태 |
|--------|------|
| 🆕 | New (생성됨) |
| 🏃 | In Progress (진행 중) |
| ✅ | Completed (완료됨) |
| ⏸️ | Paused (일시 중지) |
| ❌ | Cancelled (취소됨) |

## TDD 단계 아이콘

| 아이콘 | 단계 |
|--------|------|
| 🔴 | RED (테스트 작성) |
| 🟢 | GREEN (구현) |
| 🔵 | REFACTOR (개선) |
| ✋ | Quality Gate (검증) |
