---
name: project-release
description: "릴리즈 관리. 버전 관리, 릴리즈 노트, 태그 생성, npm/Docker 배포. Use for release management. Keywords: release, version, publish, npm, docker, tag."
---

# Release Management

소프트웨어 릴리즈를 관리하고 자동화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: version-bumper
    trigger: 버전 업데이트 시
    role: SemVer 기반 버전 결정

  - name: release-noter
    trigger: 릴리즈 노트 생성 시
    role: 변경사항 요약 및 릴리즈 노트 작성

  - name: publisher
    trigger: 배포 시
    role: npm/Docker 배포 자동화
```

## release-please 설정

```yaml
# .github/release-please.yml
primaryBranch: main
releaseType: node
changelog-sections:
  - type: feat
    section: "Features"
    hidden: false
  - type: fix
    section: "Bug Fixes"
    hidden: false
  - type: perf
    section: "Performance"
    hidden: false
  - type: revert
    section: "Reverts"
    hidden: false
  - type: docs
    section: "Documentation"
    hidden: true
  - type: chore
    section: "Miscellaneous"
    hidden: true

bumpMinorPreMajor: true
bumpPatchForMinorPreMajor: true
```

## GitHub Actions 워크플로우

```yaml
# .github/workflows/release.yml
name: Release

on:
  push:
    branches: [main]

permissions:
  contents: write
  pull-requests: write
  packages: write

jobs:
  release-please:
    runs-on: ubuntu-latest
    outputs:
      release_created: ${{ steps.release.outputs.release_created }}
      tag_name: ${{ steps.release.outputs.tag_name }}
    steps:
      - uses: google-github-actions/release-please-action@v4
        id: release
        with:
          release-type: node

  publish-npm:
    needs: release-please
    if: needs.release-please.outputs.release_created == 'true'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: pnpm/action-setup@v2
        with:
          version: 8

      - uses: actions/setup-node@v4
        with:
          node-version: 20
          registry-url: "https://registry.npmjs.org"
          cache: "pnpm"

      - run: pnpm install --frozen-lockfile
      - run: pnpm build
      - run: pnpm publish --access public
        env:
          NODE_AUTH_TOKEN: ${{ secrets.NPM_TOKEN }}

  publish-docker:
    needs: release-please
    if: needs.release-please.outputs.release_created == 'true'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3

      - name: Login to GHCR
        uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - name: Extract metadata
        id: meta
        uses: docker/metadata-action@v5
        with:
          images: ghcr.io/${{ github.repository }}
          tags: |
            type=semver,pattern={{version}},value=${{ needs.release-please.outputs.tag_name }}
            type=semver,pattern={{major}}.{{minor}},value=${{ needs.release-please.outputs.tag_name }}
            type=raw,value=latest

      - name: Build and push
        uses: docker/build-push-action@v5
        with:
          context: .
          push: true
          tags: ${{ steps.meta.outputs.tags }}
          labels: ${{ steps.meta.outputs.labels }}
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

## 수동 릴리즈 스크립트

```bash
#!/bin/bash
# scripts/release.sh

set -euo pipefail

# Configuration
CURRENT_VERSION=$(node -p "require('./package.json').version")
RELEASE_TYPE=${1:-patch}  # major, minor, patch

echo "Current version: $CURRENT_VERSION"
echo "Release type: $RELEASE_TYPE"

# Ensure clean working directory
if [[ -n $(git status --porcelain) ]]; then
  echo "Error: Working directory is not clean"
  exit 1
fi

# Ensure on main branch
CURRENT_BRANCH=$(git branch --show-current)
if [[ "$CURRENT_BRANCH" != "main" ]]; then
  echo "Error: Must be on main branch"
  exit 1
fi

# Pull latest
git pull origin main

# Run tests
echo "Running tests..."
pnpm test

# Bump version
echo "Bumping version..."
NEW_VERSION=$(npm version $RELEASE_TYPE --no-git-tag-version)
echo "New version: $NEW_VERSION"

# Update changelog
echo "Generating changelog..."
npx conventional-changelog -p angular -i CHANGELOG.md -s

# Commit and tag
git add package.json CHANGELOG.md
git commit -m "chore(release): $NEW_VERSION"
git tag -a "$NEW_VERSION" -m "Release $NEW_VERSION"

# Push
echo "Pushing to remote..."
git push origin main --tags

echo ""
echo "✅ Release $NEW_VERSION created!"
echo "GitHub Actions will handle publishing."
```

## 릴리즈 체크리스트

```yaml
releaseChecklist:
  preRelease:
    - "[ ] 모든 테스트 통과"
    - "[ ] 문서 업데이트"
    - "[ ] CHANGELOG 업데이트"
    - "[ ] Breaking changes 확인"
    - "[ ] 마이그레이션 가이드 작성 (필요시)"

  release:
    - "[ ] 버전 태그 생성"
    - "[ ] GitHub Release 생성"
    - "[ ] npm 배포"
    - "[ ] Docker 이미지 배포"

  postRelease:
    - "[ ] 배포 확인"
    - "[ ] 릴리즈 공지"
    - "[ ] 이슈 클로즈"
```

## 출력 형식

```
🚀 릴리즈 완료

버전: v1.2.0
유형: Minor Release
태그: v1.2.0

변경사항:
- feat: Add user authentication
- feat: Add dark mode support
- fix: Fix memory leak in cache
- perf: Optimize database queries

배포 상태:
✅ GitHub Release 생성
✅ npm 배포 (1.2.0)
✅ Docker 이미지 배포 (ghcr.io/org/app:1.2.0)

링크:
- Release: https://github.com/org/repo/releases/tag/v1.2.0
- npm: https://www.npmjs.com/package/my-package
- Docker: ghcr.io/org/app:1.2.0
```

## 관련 명령어

- `/doc-changelog` - CHANGELOG 생성
- `/devops-cd` - CD 파이프라인
- `/util-version` - 버전 관리
