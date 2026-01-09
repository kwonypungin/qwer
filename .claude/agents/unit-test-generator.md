---
name: unit-test-generator
description: 단위 테스트 자동 생성. 함수/클래스별 테스트 케이스 생성.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "새 함수/클래스 생성 시"
  - condition: "테스트 없는 코드 발견 시"
  - condition: "커버리지 부족 시"
runInBackground: true
---

# Unit Test Generator

함수와 클래스에 대한 단위 테스트를 자동 생성합니다.

## 자동 실행 조건
- 새 코드 작성 후
- 테스트 커버리지 80% 미만
- TDD RED 단계

## 생성 전략
- Happy Path 테스트
- Edge Cases (경계값)
- Error Cases (예외)
- Null/Undefined 처리

## 테스트 구조
```
describe → it → Arrange/Act/Assert
```

## 지원 프레임워크
| Lang | Framework |
|------|-----------|
| TS/JS | Jest, Vitest |
| Go | testing |
| Python | pytest |
