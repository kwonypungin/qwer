---
name: util-commit
description: "커밋 관리. Conventional Commits, 커밋 메시지 생성, 커밋 히스토리 정리. Use for commit management. Keywords: commit, conventional, message, history, squash."
---

# Commit Management

Conventional Commits 기반의 커밋 관리를 자동화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: message-generator
    trigger: 커밋 메시지 생성 시
    role: 변경사항 분석 및 커밋 메시지 생성

  - name: history-analyzer
    trigger: 히스토리 분석 시
    role: 커밋 히스토리 분석 및 정리 제안

  - name: lint-checker
    trigger: 커밋 린트 시
    role: 커밋 메시지 형식 검증
```

## Conventional Commits

```yaml
conventionalCommits:
  format: "<type>(<scope>): <description>"

  types:
    feat: "새로운 기능 추가"
    fix: "버그 수정"
    docs: "문서 변경"
    style: "코드 스타일 변경 (포맷팅, 세미콜론 등)"
    refactor: "리팩토링 (기능/버그 수정 없이)"
    perf: "성능 개선"
    test: "테스트 추가/수정"
    build: "빌드 시스템/외부 의존성 변경"
    ci: "CI 설정 변경"
    chore: "기타 변경 (소스/테스트 제외)"
    revert: "이전 커밋 되돌리기"

  examples:
    - "feat(auth): add user login functionality"
    - "fix(api): resolve null pointer exception"
    - "docs(readme): update installation guide"
    - "refactor(utils): simplify date formatting logic"
    - "test(user): add unit tests for UserService"

  breakingChange:
    marker: "BREAKING CHANGE: "
    footer: true
    example: |
      feat(api)!: change response format

      BREAKING CHANGE: API response now returns data in `items` instead of `results`
```

## commitlint 설정

```javascript
// commitlint.config.js
module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: {
    'type-enum': [
      2,
      'always',
      [
        'feat',
        'fix',
        'docs',
        'style',
        'refactor',
        'perf',
        'test',
        'build',
        'ci',
        'chore',
        'revert',
      ],
    ],
    'scope-case': [2, 'always', 'kebab-case'],
    'subject-case': [2, 'always', 'lower-case'],
    'subject-empty': [2, 'never'],
    'subject-full-stop': [2, 'never', '.'],
    'body-leading-blank': [2, 'always'],
    'footer-leading-blank': [2, 'always'],
  },
};
```

## Commitizen 설정

```json
// package.json
{
  "scripts": {
    "commit": "cz"
  },
  "config": {
    "commitizen": {
      "path": "@commitlint/cz-commitlint"
    }
  }
}
```

## 인터랙티브 커밋 스크립트

```bash
#!/bin/bash
# scripts/smart-commit.sh

# Git diff 분석
DIFF=$(git diff --staged --stat)

if [ -z "$DIFF" ]; then
  echo "❌ No staged changes"
  exit 1
fi

echo "📝 Staged changes:"
echo "$DIFF"
echo ""

# 커밋 타입 선택
echo "Select commit type:"
select TYPE in feat fix docs style refactor perf test build ci chore revert; do
  if [ -n "$TYPE" ]; then
    break
  fi
done

# Scope 입력
read -p "Scope (optional, e.g., auth, api): " SCOPE

# Description 입력
read -p "Description: " DESC

# Breaking change 확인
read -p "Is this a breaking change? (y/N): " BREAKING

# 커밋 메시지 구성
if [ -n "$SCOPE" ]; then
  if [ "$BREAKING" = "y" ] || [ "$BREAKING" = "Y" ]; then
    MESSAGE="${TYPE}(${SCOPE})!: ${DESC}"
  else
    MESSAGE="${TYPE}(${SCOPE}): ${DESC}"
  fi
else
  if [ "$BREAKING" = "y" ] || [ "$BREAKING" = "Y" ]; then
    MESSAGE="${TYPE}!: ${DESC}"
  else
    MESSAGE="${TYPE}: ${DESC}"
  fi
fi

# Body 입력 (선택)
read -p "Add body? (y/N): " ADD_BODY
if [ "$ADD_BODY" = "y" ] || [ "$ADD_BODY" = "Y" ]; then
  echo "Enter body (empty line to finish):"
  BODY=""
  while IFS= read -r line; do
    [ -z "$line" ] && break
    BODY="${BODY}${line}\n"
  done
  MESSAGE="${MESSAGE}\n\n${BODY}"
fi

# Breaking change footer
if [ "$BREAKING" = "y" ] || [ "$BREAKING" = "Y" ]; then
  read -p "Breaking change description: " BREAKING_DESC
  MESSAGE="${MESSAGE}\n\nBREAKING CHANGE: ${BREAKING_DESC}"
fi

# 커밋 실행
echo ""
echo "Commit message:"
echo -e "$MESSAGE"
echo ""
read -p "Proceed with commit? (Y/n): " CONFIRM

if [ "$CONFIRM" != "n" ] && [ "$CONFIRM" != "N" ]; then
  git commit -m "$(echo -e "$MESSAGE")"
  echo "✅ Committed successfully!"
else
  echo "❌ Commit cancelled"
fi
```

## 커밋 히스토리 정리

```bash
#!/bin/bash
# scripts/cleanup-commits.sh

COMMAND=$1
COUNT=${2:-5}

case $COMMAND in
  squash)
    echo "Squashing last $COUNT commits..."
    git rebase -i HEAD~$COUNT
    ;;

  fixup)
    # 마지막 커밋에 현재 변경사항 추가
    git commit --fixup HEAD
    git rebase -i --autosquash HEAD~2
    ;;

  reword)
    # 마지막 커밋 메시지 수정
    git commit --amend
    ;;

  split)
    # 마지막 커밋 분할
    git reset HEAD~1
    echo "Changes unstaged. Add and commit separately."
    ;;

  *)
    echo "Usage: cleanup-commits.sh <command> [count]"
    echo ""
    echo "Commands:"
    echo "  squash <n>  - Squash last n commits"
    echo "  fixup       - Add to last commit"
    echo "  reword      - Edit last commit message"
    echo "  split       - Split last commit"
    ;;
esac
```

## 출력 형식

```
📝 커밋 설정 완료

형식: Conventional Commits

설정된 도구:
✅ commitlint (커밋 메시지 검증)
✅ Commitizen (인터랙티브 커밋)
✅ Husky (commit-msg 훅)

커밋 타입:
- feat: 새 기능
- fix: 버그 수정
- docs: 문서
- refactor: 리팩토링
- test: 테스트
- chore: 기타

스크립트:
- npm run commit - 인터랙티브 커밋
- scripts/smart-commit.sh - 스마트 커밋
- scripts/cleanup-commits.sh - 히스토리 정리

예시:
feat(auth): add OAuth2 login support
fix(api): handle null response correctly
```

## 관련 명령어

- `/util-git` - Git 워크플로우
- `/util-pr` - PR 관리
- `/doc-changelog` - CHANGELOG 생성
