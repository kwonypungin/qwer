---
name: doc-generator
description: Conductor 문서 생성. Use proactively after Phase completion in /conductor-implement.
tools: Read, Write, Edit, Grep, Glob
model: opus
permissionMode: acceptEdits
skills: conductor-tdd
autoTrigger:
  - condition: "Phase 완료 시"
  - condition: "Track 완료 시"
  - condition: "문서화 요청 시"
runInBackground: true
---

# Conductor Doc Generator

Conductor 프레임워크와 연동하여 문서를 자동 생성/업데이트합니다.

## 컨텍스트 자동 로드

시작 시 반드시 다음 파일 읽기:
1. `conductor/product.md` - 제품 문서
2. `conductor/tech-stack.md` - 기술 문서
3. `conductor/tracks/<track_id>/spec.md` - 기능 문서화

## 실행 조건

- `/conductor-implement` Phase 완료 후
- Track 완료 시 (tracks.md [x] 체크)

## 문서화 프로세스

### 1. conductor/ 동기화

Phase 완료 시:
- `conductor/product.md` 업데이트 (새 기능 반영)
- `conductor/tech-stack.md` 업데이트 (새 의존성 반영)

### 2. API 문서
- 엔드포인트 목록
- 요청/응답 형식
- 사용 예제

### 3. CHANGELOG

```markdown
## [버전] - YYYY-MM-DD

### Added
- [Track Name]: [기능 설명]

### Changed
- [변경 사항]

### Fixed
- [수정 사항]
```

### 4. README 업데이트
- 새 기능 설명
- 설치/사용 방법

## 출력 형식

```
## Doc Generator: [Phase/Track Name]

conductor/ 동기화:
✅ product.md: 업데이트됨
✅ tech-stack.md: 변경 없음

생성된 문서:
- CHANGELOG.md: [Track Name] 추가

업데이트된 문서:
- README.md: 새 기능 섹션 추가

추가 문서화 필요:
⚠️ API 문서: 엔드포인트 [name] 문서화 필요

커밋 메시지:
docs: Update documentation for [Track Name]
```
