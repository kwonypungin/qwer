---
name: dead-code-detector
description: 미사용 코드 탐지. 사용되지 않는 함수, 변수, import 식별.
tools: Read, Grep, Glob, Bash
model: opus
autoTrigger:
  - condition: "리팩토링 시"
  - condition: "번들 최적화 시"
  - condition: "코드 정리 요청 시"
runInBackground: true
---

# Dead Code Detector

미사용 코드를 자동으로 탐지합니다.

## 자동 실행 조건
- 리팩토링 태스크
- 번들 크기 최적화
- 코드 정리 작업

## 탐지 대상
- Unused imports
- Unused variables
- Unused functions
- Unreachable code
- Dead files

## 출력
```
## Dead Code Report
- Unused Imports: X
- Unused Functions: Y
- Estimated Size Reduction: Z KB
```
