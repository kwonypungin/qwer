---
name: util-pr
description: "Pull Request 관리. PR 생성, 리뷰 요청, 템플릿, 자동 머지. Use for PR management. Keywords: pr, pull-request, review, merge, github."
---

# Pull Request Management

Pull Request 워크플로우를 자동화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: pr-creator
    trigger: PR 생성 시
    role: PR 제목, 설명 자동 생성

  - name: reviewer-assigner
    trigger: 리뷰어 할당 시
    role: 적절한 리뷰어 추천 및 할당

  - name: merge-checker
    trigger: 머지 검사 시
    role: 머지 조건 확인 및 자동 머지
```

## PR 템플릿

```markdown
<!-- .github/PULL_REQUEST_TEMPLATE.md -->
## Summary

<!-- 변경사항 요약 (1-3문장) -->

## Type of Change

- [ ] 🐛 Bug fix (non-breaking)
- [ ] ✨ New feature (non-breaking)
- [ ] 💥 Breaking change
- [ ] 📝 Documentation update
- [ ] 🔧 Configuration change
- [ ] ♻️ Refactoring

## Related Issues

<!-- 관련 이슈 링크 -->
Closes #

## Changes Made

<!-- 상세 변경사항 -->
- Change 1
- Change 2

## Screenshots

<!-- UI 변경 시 스크린샷 -->

## Testing

<!-- 테스트 방법 -->
- [ ] Unit tests added/updated
- [ ] Integration tests added/updated
- [ ] Manual testing completed

## Checklist

- [ ] Code follows project style guidelines
- [ ] Self-reviewed the code
- [ ] Added necessary documentation
- [ ] No new warnings generated
- [ ] Tests pass locally
```

## GitHub CLI PR 스크립트

```bash
#!/bin/bash
# scripts/create-pr.sh

# 현재 브랜치
BRANCH=$(git branch --show-current)
BASE=${1:-develop}

# 브랜치에서 정보 추출
# feature/PROJ-123-user-auth -> PROJ-123
TICKET=$(echo "$BRANCH" | grep -oP '(?<=feature/|fix/|hotfix/)[A-Z]+-\d+' || echo "")

# 커밋 메시지에서 제목 생성
TITLE=$(git log $BASE..HEAD --oneline | head -1 | cut -d' ' -f2-)

# PR 설명 생성
COMMITS=$(git log $BASE..HEAD --oneline)
BODY=$(cat << EOF
## Summary

<!-- 변경사항 요약 -->

## Related Issues

${TICKET:+Closes #$TICKET}

## Changes Made

\`\`\`
$COMMITS
\`\`\`

## Testing

- [ ] Unit tests
- [ ] Manual testing
EOF
)

# PR 생성
echo "Creating PR..."
echo "Title: $TITLE"
echo "Base: $BASE"
echo ""

gh pr create \
  --title "$TITLE" \
  --body "$BODY" \
  --base "$BASE" \
  --assignee "@me" \
  --draft

echo "✅ PR created!"
```

## 자동 리뷰어 할당

```yaml
# .github/CODEOWNERS
# 전역 소유자
* @team-lead

# 프론트엔드
/src/components/ @frontend-team
/src/pages/ @frontend-team

# 백엔드
/src/api/ @backend-team
/src/services/ @backend-team

# 인프라
/terraform/ @devops-team
/.github/workflows/ @devops-team

# 문서
/docs/ @docs-team
*.md @docs-team
```

## GitHub Actions 자동화

```yaml
# .github/workflows/pr-automation.yml
name: PR Automation

on:
  pull_request:
    types: [opened, synchronize, ready_for_review]

jobs:
  auto-label:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/labeler@v5
        with:
          repo-token: "${{ secrets.GITHUB_TOKEN }}"

  size-label:
    runs-on: ubuntu-latest
    steps:
      - uses: codelytv/pr-size-labeler@v1
        with:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          xs_label: 'size/xs'
          xs_max_size: 10
          s_label: 'size/s'
          s_max_size: 100
          m_label: 'size/m'
          m_max_size: 500
          l_label: 'size/l'
          l_max_size: 1000
          xl_label: 'size/xl'

  auto-assign:
    runs-on: ubuntu-latest
    steps:
      - uses: kentaro-m/auto-assign-action@v1
        with:
          configuration-path: '.github/auto-assign.yml'

  check-title:
    runs-on: ubuntu-latest
    steps:
      - uses: amannn/action-semantic-pull-request@v5
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

```yaml
# .github/auto-assign.yml
addReviewers: true
addAssignees: true

reviewers:
  - team-reviewers

numberOfReviewers: 2

assignees:
  - author
```

## 자동 머지

```yaml
# .github/workflows/auto-merge.yml
name: Auto Merge

on:
  pull_request:
    types: [labeled]

jobs:
  auto-merge:
    if: github.event.label.name == 'auto-merge'
    runs-on: ubuntu-latest
    steps:
      - uses: pascalgn/automerge-action@v0.15.6
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          MERGE_LABELS: "auto-merge"
          MERGE_METHOD: "squash"
          MERGE_COMMIT_MESSAGE: "pull-request-title"
          UPDATE_METHOD: "rebase"
```

## PR 체크리스트 스크립트

```bash
#!/bin/bash
# scripts/pr-checklist.sh

echo "🔍 PR 체크리스트 확인..."

ERRORS=0

# 1. 테스트 통과
echo "📋 테스트 실행..."
if ! npm test; then
  echo "❌ 테스트 실패"
  ERRORS=$((ERRORS + 1))
fi

# 2. 린트 통과
echo "📋 린트 확인..."
if ! npm run lint; then
  echo "❌ 린트 오류"
  ERRORS=$((ERRORS + 1))
fi

# 3. 타입 체크
echo "📋 타입 체크..."
if ! npm run typecheck; then
  echo "❌ 타입 오류"
  ERRORS=$((ERRORS + 1))
fi

# 4. 빌드 성공
echo "📋 빌드 확인..."
if ! npm run build; then
  echo "❌ 빌드 실패"
  ERRORS=$((ERRORS + 1))
fi

# 5. 커밋 메시지 형식
echo "📋 커밋 메시지 확인..."
COMMITS=$(git log develop..HEAD --format="%s")
while IFS= read -r commit; do
  if ! echo "$commit" | grep -qE "^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\(.+\))?!?: .+"; then
    echo "❌ 잘못된 커밋 메시지: $commit"
    ERRORS=$((ERRORS + 1))
  fi
done <<< "$COMMITS"

# 결과
echo ""
if [ $ERRORS -eq 0 ]; then
  echo "✅ 모든 체크 통과!"
else
  echo "❌ $ERRORS 개 오류 발견"
  exit 1
fi
```

## 출력 형식

```
🔀 PR 생성 완료

PR #123: feat(auth): add OAuth2 login support
브랜치: feature/PROJ-456-oauth → develop

상태:
✅ CI 통과
✅ 리뷰어 할당 (2명)
⏳ 리뷰 대기 중

라벨:
- feature
- size/m
- needs-review

리뷰어:
- @frontend-lead
- @security-team

체크리스트:
✅ 테스트 통과
✅ 린트 통과
✅ 타입 체크 통과
✅ 빌드 성공

링크: https://github.com/org/repo/pull/123
```

## 관련 명령어

- `/util-git` - Git 워크플로우
- `/util-commit` - 커밋 관리
- `/devops-ci` - CI 설정
