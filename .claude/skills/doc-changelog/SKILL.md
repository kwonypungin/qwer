---
name: doc-changelog
description: "CHANGELOG 자동 생성. Conventional Commits 기반, Keep a Changelog 형식. 버전별 변경사항 정리. Use for changelog generation. Keywords: changelog, release-notes, conventional-commits, versioning, history."
---

# Changelog Generator

Conventional Commits를 기반으로 CHANGELOG를 자동 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: commit-analyzer
    trigger: 커밋 분석 시
    role: Conventional Commits 파싱 및 분류

  - name: version-calculator
    trigger: 버전 계산 시
    role: SemVer 기반 다음 버전 결정

  - name: changelog-writer
    trigger: 변경로그 작성 시
    role: Keep a Changelog 형식으로 작성
```

## Conventional Commits 형식

```yaml
# 커밋 타입별 분류
commitTypes:
  feat: "Features"       # 새 기능 추가
  fix: "Bug Fixes"       # 버그 수정
  docs: "Documentation"  # 문서 수정
  style: "Styles"        # 코드 스타일 변경
  refactor: "Refactoring" # 리팩토링
  perf: "Performance"    # 성능 개선
  test: "Tests"          # 테스트 추가/수정
  build: "Build"         # 빌드 설정 변경
  ci: "CI"               # CI 설정 변경
  chore: "Chores"        # 기타 변경

# 버전 영향
versionBump:
  major: "BREAKING CHANGE" # 주요 버전
  minor: ["feat"]          # 부 버전
  patch: ["fix", "perf"]   # 패치 버전
```

## standard-version 설정

```javascript
// .versionrc.js
module.exports = {
  types: [
    { type: 'feat', section: 'Features' },
    { type: 'fix', section: 'Bug Fixes' },
    { type: 'docs', section: 'Documentation' },
    { type: 'style', section: 'Styles', hidden: true },
    { type: 'refactor', section: 'Code Refactoring' },
    { type: 'perf', section: 'Performance Improvements' },
    { type: 'test', section: 'Tests', hidden: true },
    { type: 'build', section: 'Build System' },
    { type: 'ci', section: 'CI', hidden: true },
    { type: 'chore', section: 'Miscellaneous', hidden: true },
  ],
  commitUrlFormat: 'https://github.com/{{owner}}/{{repository}}/commit/{{hash}}',
  compareUrlFormat: 'https://github.com/{{owner}}/{{repository}}/compare/{{previousTag}}...{{currentTag}}',
  issueUrlFormat: 'https://github.com/{{owner}}/{{repository}}/issues/{{id}}',
  userUrlFormat: 'https://github.com/{{user}}',
  releaseCommitMessageFormat: 'chore(release): {{currentTag}}',
  header: '# Changelog\n\nAll notable changes to this project will be documented in this file.\n',
};
```

## CHANGELOG 템플릿

```markdown
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- 새로운 기능들

### Changed
- 기존 기능의 변경사항

### Deprecated
- 곧 제거될 기능

### Removed
- 제거된 기능

### Fixed
- 버그 수정

### Security
- 보안 관련 수정

## [1.0.0] - 2025-01-10

### Added
- 초기 릴리즈
- 사용자 인증 기능 추가 (#123)
- API 엔드포인트 구현 (#124)

### Fixed
- 로그인 시 발생하던 세션 오류 수정 (#125)

[Unreleased]: https://github.com/user/repo/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/user/repo/releases/tag/v1.0.0
```

## release-please 설정

```yaml
# .github/release-please.yml
releaseType: node
packageName: my-package
bumpMinorPreMajor: true
bumpPatchForMinorPreMajor: true
changelogSections:
  - type: feat
    section: Features
  - type: fix
    section: Bug Fixes
  - type: perf
    section: Performance Improvements
  - type: docs
    section: Documentation
  - type: refactor
    section: Code Refactoring
    hidden: false
```

## 스크립트

```bash
#!/bin/bash
# scripts/generate-changelog.sh

echo "📝 CHANGELOG 생성..."

# conventional-changelog-cli 사용
npx conventional-changelog -p angular -i CHANGELOG.md -s -r 0

# 또는 standard-version 사용
# npx standard-version --dry-run

echo "✅ CHANGELOG.md 업데이트 완료"
```

## 출력 형식

```
📝 CHANGELOG 생성 완료

분석된 커밋: 45개
기간: v1.0.0...HEAD

변경 요약:
- Features: 5개
- Bug Fixes: 12개
- Performance: 3개
- Documentation: 8개
- Breaking Changes: 1개

다음 버전: 2.0.0 (Breaking Change 포함)

업데이트된 파일:
- CHANGELOG.md
- package.json (버전 업데이트)
```

## 관련 명령어

- `/doc-readme` - README 생성
- `/doc-release` - 릴리즈 노트
- `/util-version` - 버전 관리
