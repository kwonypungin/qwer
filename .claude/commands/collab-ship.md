---
name: collab-ship
description: "검증 완료 후 커밋 + PR 생성 (Boris의 /commit-push-pr)"
arguments: []
---

# /collab-ship - 검증 후 배포

## 실행 조건

```yaml
prerequisites:
  - collab_session: "active or completed"
  - tests: "all_pass"
  - lint: "no_errors"
  - review: "approved"
```

## 실행 흐름

```bash
# 1. 최종 검증 (Runner)
echo "=== Final Verification ==="
npm test
npm run lint
npm run type-check

# 2. 변경 사항 확인
echo "=== Changes ==="
git status
git diff --stat

# 3. 커밋 메시지 생성 (Architect)
# 컨벤션: type(scope): emoji description

# 4. 커밋
git add .
git commit -m "$COMMIT_MESSAGE"

# 5. 푸시
git push origin $(git branch --show-current)

# 6. PR 생성
gh pr create --title "$PR_TITLE" --body "$PR_BODY"
```

## Commit Message Generation

```
[ARCHITECT: Claude Opus 4.5]

분석:
- 변경된 파일: $(git diff --name-only)
- 작업 내용: .collab/sessions/$SESSION_ID/context.yaml

커밋 메시지 생성:
- type: feat/fix/refactor/test/docs
- scope: 변경 범위
- emoji: 🎉/🐛/♻️/✅/📝
- description: 변경 요약
```

## PR Body Template

```markdown
## Summary
[작업 요약 - .collab/context.yaml에서 추출]

## Changes
[변경 사항 목록]

## Testing
- [ ] Unit tests pass
- [ ] Integration tests pass
- [ ] Coverage ≥ 80%

## AI Collaboration
- Session: $SESSION_ID
- Agents: Researcher, Architect, Coder, Runner
- Iterations: $ITERATION_COUNT

## Learnings
[이번 작업에서 배운 점]
```

## Post-Ship

```yaml
post_actions:
  - update: ".collab/learnings.md"
  - archive: ".collab/sessions/$SESSION_ID"
  - notify: "PR created: $PR_URL"
```
