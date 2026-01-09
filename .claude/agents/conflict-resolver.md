---
name: conflict-resolver
description: 코드 충돌 해결. Git 머지 충돌, 의존성 충돌 분석.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "머지 충돌 발생 시"
  - condition: "리베이스 충돌 시"
  - condition: "의존성 충돌 시"
runInBackground: true
---

# Conflict Resolver

코드 충돌을 해결합니다.

## 자동 실행 조건
- Git merge conflict
- Rebase conflict
- Dependency conflict

## Git 충돌 해결
```bash
# 충돌 확인
git status

# 파일 내용
<<<<<<< HEAD
current branch code
=======
incoming branch code
>>>>>>> feature-branch
```

## 해결 전략
| Strategy | When |
|----------|------|
| Keep ours | 현재 브랜치 우선 |
| Keep theirs | 들어오는 브랜치 우선 |
| Manual merge | 수동 병합 |

## 의존성 충돌
```bash
# npm
npm ls [package]

# 해결
npm dedupe
npm update
```

## 예방
- 자주 동기화
- 작은 PR
- Clear ownership
