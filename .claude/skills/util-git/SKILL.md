---
name: util-git
description: "Git 워크플로우 자동화. 브랜치 전략, 머지 정책, 충돌 해결, 히스토리 관리. Use for Git workflow, branch management. Keywords: git, branch, merge, rebase, workflow."
---

# Git Workflow

Git 워크플로우를 자동화하고 브랜치 전략을 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: branch-manager
    trigger: 브랜치 관리 시
    role: 브랜치 생성, 정리, 전략 관리

  - name: conflict-resolver
    trigger: 충돌 해결 시
    role: 머지 충돌 분석 및 해결 가이드

  - name: history-cleaner
    trigger: 히스토리 정리 시
    role: 커밋 히스토리 정리 및 최적화
```

## 브랜치 전략 (Git Flow)

```yaml
branchStrategy:
  main:
    purpose: "프로덕션 코드"
    protected: true
    mergeFrom: ["release/*", "hotfix/*"]

  develop:
    purpose: "다음 릴리즈 개발"
    protected: true
    mergeFrom: ["feature/*"]

  feature:
    pattern: "feature/{ticket}-{description}"
    from: "develop"
    to: "develop"
    example: "feature/PROJ-123-user-authentication"

  release:
    pattern: "release/{version}"
    from: "develop"
    to: ["main", "develop"]
    example: "release/1.2.0"

  hotfix:
    pattern: "hotfix/{version}-{description}"
    from: "main"
    to: ["main", "develop"]
    example: "hotfix/1.2.1-fix-login"
```

## Git 별칭 설정

```bash
# ~/.gitconfig
[alias]
    # 브랜치 관리
    co = checkout
    cob = checkout -b
    br = branch
    brd = branch -d
    brD = branch -D

    # 커밋
    ci = commit
    cm = commit -m
    ca = commit --amend
    can = commit --amend --no-edit

    # 상태
    st = status -sb
    df = diff
    dfs = diff --staged

    # 로그
    lg = log --oneline --graph --decorate -20
    lga = log --oneline --graph --decorate --all
    last = log -1 HEAD --stat

    # 리베이스
    rb = rebase
    rbi = rebase -i
    rbc = rebase --continue
    rba = rebase --abort

    # 스태시
    ss = stash save
    sp = stash pop
    sl = stash list

    # 정리
    cleanup = !git branch --merged | grep -v '\\*\\|main\\|develop' | xargs -n 1 git branch -d
    prune-remote = fetch --prune

    # 실행 취소
    undo = reset HEAD~1 --mixed
    unstage = reset HEAD --
```

## 브랜치 관리 스크립트

```bash
#!/bin/bash
# scripts/git-flow.sh

COMMAND=$1
shift

case $COMMAND in
  feature-start)
    TICKET=$1
    DESCRIPTION=$2
    BRANCH="feature/${TICKET}-${DESCRIPTION}"

    git checkout develop
    git pull origin develop
    git checkout -b "$BRANCH"
    echo "✅ Created branch: $BRANCH"
    ;;

  feature-finish)
    BRANCH=$(git branch --show-current)
    if [[ ! $BRANCH == feature/* ]]; then
      echo "❌ Not on a feature branch"
      exit 1
    fi

    git checkout develop
    git pull origin develop
    git merge --no-ff "$BRANCH"
    git branch -d "$BRANCH"
    echo "✅ Merged and deleted: $BRANCH"
    ;;

  release-start)
    VERSION=$1
    BRANCH="release/${VERSION}"

    git checkout develop
    git pull origin develop
    git checkout -b "$BRANCH"

    # Update version
    npm version "$VERSION" --no-git-tag-version
    git add package.json
    git commit -m "chore: bump version to $VERSION"

    echo "✅ Created release branch: $BRANCH"
    ;;

  release-finish)
    BRANCH=$(git branch --show-current)
    if [[ ! $BRANCH == release/* ]]; then
      echo "❌ Not on a release branch"
      exit 1
    fi

    VERSION=${BRANCH#release/}

    # Merge to main
    git checkout main
    git merge --no-ff "$BRANCH" -m "release: $VERSION"
    git tag -a "v$VERSION" -m "Release $VERSION"

    # Merge to develop
    git checkout develop
    git merge --no-ff "$BRANCH" -m "release: $VERSION"

    # Cleanup
    git branch -d "$BRANCH"
    git push origin main develop --tags

    echo "✅ Released: v$VERSION"
    ;;

  hotfix-start)
    VERSION=$1
    DESCRIPTION=$2
    BRANCH="hotfix/${VERSION}-${DESCRIPTION}"

    git checkout main
    git pull origin main
    git checkout -b "$BRANCH"

    echo "✅ Created hotfix branch: $BRANCH"
    ;;

  hotfix-finish)
    BRANCH=$(git branch --show-current)
    if [[ ! $BRANCH == hotfix/* ]]; then
      echo "❌ Not on a hotfix branch"
      exit 1
    fi

    # Merge to main
    git checkout main
    git merge --no-ff "$BRANCH"

    # Merge to develop
    git checkout develop
    git merge --no-ff "$BRANCH"

    git branch -d "$BRANCH"
    echo "✅ Hotfix merged to main and develop"
    ;;

  cleanup)
    # Remove merged branches
    git fetch --prune
    git branch --merged | grep -v '\*\|main\|develop' | xargs -n 1 git branch -d
    echo "✅ Cleaned up merged branches"
    ;;

  *)
    echo "Usage: git-flow.sh <command> [args]"
    echo ""
    echo "Commands:"
    echo "  feature-start <ticket> <description>"
    echo "  feature-finish"
    echo "  release-start <version>"
    echo "  release-finish"
    echo "  hotfix-start <version> <description>"
    echo "  hotfix-finish"
    echo "  cleanup"
    ;;
esac
```

## 머지 충돌 해결 가이드

```yaml
conflictResolution:
  steps:
    1: "git status로 충돌 파일 확인"
    2: "충돌 마커 (<<<, ===, >>>) 찾기"
    3: "각 변경사항 이해 및 병합"
    4: "git add로 해결된 파일 스테이징"
    5: "git commit으로 머지 완료"

  tools:
    vscode: "Git Lens + Merge Editor"
    cli: "git mergetool (vimdiff, kdiff3)"

  commonPatterns:
    bothModified:
      description: "같은 줄을 다르게 수정"
      resolution: "두 변경사항 검토 후 선택/병합"

    deletedVsModified:
      description: "한쪽은 삭제, 한쪽은 수정"
      resolution: "삭제가 의도적인지 확인"

    binaryFiles:
      description: "바이너리 파일 충돌"
      resolution: "git checkout --ours/--theirs 사용"
```

## 출력 형식

```
🔀 Git 워크플로우 설정 완료

브랜치 전략: Git Flow

브랜치 구조:
main ← release/* ← develop ← feature/*
  ↑
hotfix/*

생성된 스크립트:
- scripts/git-flow.sh

설정된 별칭:
- git feature-start <ticket> <desc>
- git feature-finish
- git release-start <version>
- git release-finish
- git cleanup

브랜치 보호 규칙 권장:
- main: 직접 푸시 금지, PR 필수, 2명 이상 리뷰
- develop: 직접 푸시 금지, PR 필수

다음 단계:
1. GitHub Branch Protection 설정
2. 팀에 브랜치 전략 공유
3. CI 파이프라인 연동
```

## 관련 명령어

- `/util-commit` - 커밋 관리
- `/util-pr` - PR 관리
- `/devops-ci` - CI 설정
