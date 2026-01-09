# /conductor-newTrack

새로운 기능 개발 트랙을 생성합니다.

## 사용법

```
/conductor-newTrack "기능 설명"
```

예시:
```
/conductor-newTrack "사용자 인증 기능 구현"
/conductor-newTrack "REST API 엔드포인트 추가"
/conductor-newTrack "대시보드 UI 개선"
```

## 생성 프로세스

1. **Track ID 생성**: `<feature>_<YYYYMMDD>` 형식
2. **spec-analyzer 에이전트**: 요구사항 분석
3. **plan-optimizer 에이전트**: 계획 최적화
4. **파일 생성**:
   - `conductor/tracks/<track_id>/spec.md`
   - `conductor/tracks/<track_id>/plan.md`
   - `conductor/tracks/<track_id>/metadata.json`

## spec.md 구조

```markdown
# [Track Name]

## 개요
[기능 설명]

## 사용자 스토리
As a [역할]
I want [기능]
So that [가치]

## 수용 기준
- [ ] 기준 1
- [ ] 기준 2

## 기술 요구사항
- [기술적 제약]

## 엣지 케이스
- [예외 상황]
```

## plan.md 구조

```markdown
# Implementation Plan: [Track Name]

## Phase 1: [Phase Name]

### 🔴 RED: [테스트 작성]
- [ ] 테스트 케이스 1
- [ ] 테스트 케이스 2

### 🟢 GREEN: [최소 구현]
- [ ] 구현 항목 1
- [ ] 구현 항목 2

### 🔵 REFACTOR: [코드 개선]
- [ ] 리팩토링 항목

### ✋ Quality Gate
- [ ] 커버리지 ≥80%
- [ ] 모든 테스트 통과
- [ ] 린트 통과
```

## 다음 단계

트랙 생성 후:
```
/conductor-implement
```
