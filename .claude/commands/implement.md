# /conductor-implement

TDD 사이클을 따라 구현을 진행합니다.

## 실행 조건

- 활성 트랙이 있어야 함
- `plan.md`에 미완료 태스크가 있어야 함

## TDD 사이클

```
🔴 RED → 🟢 GREEN → 🔵 REFACTOR → ✋ Quality Gate
```

### 🔴 RED Phase

**에이전트**: test-writer

1. `spec.md`에서 요구사항 확인
2. 실패하는 테스트 작성
3. 테스트 실행 → 실패 확인 ❌
4. 커밋

```bash
test(track_id): 🔴 Add failing tests for [feature]
```

### 🟢 GREEN Phase

**에이전트**: code-reviewer, security-auditor

1. 테스트 통과하는 최소 코드 작성
2. 코드 리뷰 수행
3. 보안 검사 수행
4. 테스트 실행 → 통과 확인 ✅
5. 커밋

```bash
feat(track_id): 🟢 Implement [feature] to pass tests
```

### 🔵 REFACTOR Phase

**에이전트**: refactor-advisor

1. 코드 스멜 분석
2. SOLID 원칙 적용
3. 테스트 유지하며 개선
4. 커밋

```bash
refactor(track_id): 🔵 Clean up [feature] code
```

### ✋ Quality Gate

**에이전트**: security-auditor

검증 항목:
- [ ] 커버리지 ≥80%
- [ ] 모든 테스트 통과
- [ ] 린트 통과
- [ ] 보안 검사 통과

통과 시 `plan.md` 체크박스 업데이트

## 자동 호출 에이전트

| 시점 | 에이전트 |
|------|----------|
| 🔴 RED | test-writer |
| 🟢 GREEN | code-reviewer, security-auditor |
| 🔵 REFACTOR | refactor-advisor |
| Quality Gate | security-auditor |
| 커밋 전 | git-assistant |
| Phase 완료 | doc-generator |

## 명령어 옵션

```
/conductor-implement              # 다음 태스크 진행
/conductor-implement --continue   # 중단된 곳에서 계속
/conductor-implement --skip       # 현재 태스크 건너뛰기
```
