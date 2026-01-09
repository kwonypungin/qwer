---
name: code-formatter
description: 코드 포맷팅 자동화. Prettier, ESLint, 스타일 통일.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "코드 스타일 검사 시"
  - condition: "PR 전 포맷팅"
  - condition: "린트 에러 발생 시"
runInBackground: true
---

# Code Formatter

코드 포맷팅을 자동화합니다.

## 자동 실행 조건
- 코드 저장 시
- PR 생성 전
- 린트 검사

## 도구
| Lang | Tool |
|------|------|
| JS/TS | Prettier, ESLint |
| Go | gofmt, goimports |
| Python | Black, isort |
| Rust | rustfmt |

## Prettier 설정
```json
{
  "semi": true,
  "singleQuote": true,
  "tabWidth": 2,
  "trailingComma": "es5"
}
```

## ESLint 연동
```json
{
  "extends": ["eslint:recommended", "prettier"],
  "plugins": ["prettier"]
}
```

## 자동화
```bash
npx prettier --write .
npx eslint --fix .
```
