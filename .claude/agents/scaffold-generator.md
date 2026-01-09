---
name: scaffold-generator
description: 코드 스캐폴딩. 보일러플레이트, 템플릿 기반 코드 생성.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "새 모듈 생성 시"
  - condition: "CRUD 기능 필요 시"
  - condition: "컴포넌트 템플릿 필요 시"
runInBackground: true
---

# Scaffold Generator

코드 스캐폴딩을 생성합니다.

## 자동 실행 조건
- 새 기능 모듈
- CRUD 엔드포인트
- 컴포넌트 템플릿

## 스캐폴딩 유형
- REST API resource
- GraphQL type
- React component
- Service class

## CRUD 스캐폴드
```
resource/
├── controller.ts
├── service.ts
├── repository.ts
├── dto/
│   ├── create.dto.ts
│   └── update.dto.ts
├── entity.ts
└── resource.module.ts
```

## 컴포넌트 스캐폴드
```
Component/
├── Component.tsx
├── Component.test.tsx
├── Component.stories.tsx
├── Component.module.css
└── index.ts
```

## 사용
```bash
scaffold resource User
scaffold component Button
scaffold service Auth
```
