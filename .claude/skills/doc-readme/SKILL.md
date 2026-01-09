---
name: doc-readme
description: "README 문서 자동 생성. 프로젝트 소개, 설치 가이드, 사용법, API 참조, 기여 가이드 포함. Use for README generation. Keywords: readme, documentation, markdown, guide, getting-started."
---

# README Generator

프로젝트 README.md를 자동으로 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: project-analyzer
    trigger: 프로젝트 분석 시
    role: 프로젝트 구조 및 기술 스택 분석

  - name: content-writer
    trigger: 콘텐츠 작성 시
    role: README 섹션별 콘텐츠 생성

  - name: badge-generator
    trigger: 배지 생성 시
    role: 상태 배지 및 메타데이터 생성
```

## README 템플릿

```markdown
# Project Name

<p align="center">
  <img src="logo.png" alt="Project Logo" width="200">
</p>

<p align="center">
  <a href="#"><img src="https://img.shields.io/badge/version-1.0.0-blue.svg" alt="Version"></a>
  <a href="#"><img src="https://img.shields.io/badge/license-MIT-green.svg" alt="License"></a>
  <a href="#"><img src="https://img.shields.io/badge/build-passing-brightgreen.svg" alt="Build"></a>
  <a href="#"><img src="https://img.shields.io/badge/coverage-85%25-yellow.svg" alt="Coverage"></a>
</p>

<p align="center">
  프로젝트에 대한 간결한 설명 (1-2줄)
</p>

---

## 목차

- [특징](#특징)
- [설치](#설치)
- [빠른 시작](#빠른-시작)
- [사용법](#사용법)
- [API 문서](#api-문서)
- [설정](#설정)
- [개발](#개발)
- [기여](#기여)
- [라이선스](#라이선스)

## 특징

- **기능 1**: 설명
- **기능 2**: 설명
- **기능 3**: 설명

## 설치

### 요구사항

- Node.js >= 18.0
- npm >= 9.0

### npm

\`\`\`bash
npm install project-name
\`\`\`

### yarn

\`\`\`bash
yarn add project-name
\`\`\`

## 빠른 시작

\`\`\`typescript
import { createApp } from 'project-name';

const app = createApp({
  // 설정
});

app.start();
\`\`\`

## 사용법

### 기본 사용

\`\`\`typescript
// 코드 예제
\`\`\`

### 고급 사용

\`\`\`typescript
// 고급 코드 예제
\`\`\`

## API 문서

### `createApp(options)`

앱 인스턴스를 생성합니다.

| 파라미터 | 타입 | 기본값 | 설명 |
|---------|------|--------|------|
| `port` | `number` | `3000` | 서버 포트 |
| `host` | `string` | `'localhost'` | 서버 호스트 |

**반환값**: `App` 인스턴스

## 설정

### 환경 변수

| 변수 | 설명 | 기본값 |
|-----|------|--------|
| `PORT` | 서버 포트 | `3000` |
| `NODE_ENV` | 환경 | `development` |
| `DATABASE_URL` | DB 연결 문자열 | - |

### 설정 파일

\`\`\`yaml
# config.yaml
server:
  port: 3000
  host: localhost
\`\`\`

## 개발

### 개발 환경 설정

\`\`\`bash
# 저장소 클론
git clone https://github.com/username/project-name.git
cd project-name

# 의존성 설치
npm install

# 개발 서버 실행
npm run dev
\`\`\`

### 테스트

\`\`\`bash
# 전체 테스트
npm test

# 커버리지
npm run test:coverage
\`\`\`

### 빌드

\`\`\`bash
npm run build
\`\`\`

## 기여

기여를 환영합니다! [CONTRIBUTING.md](CONTRIBUTING.md)를 확인해주세요.

1. Fork
2. Feature 브랜치 생성 (`git checkout -b feature/amazing`)
3. 커밋 (`git commit -m 'feat: Add amazing feature'`)
4. Push (`git push origin feature/amazing`)
5. Pull Request 생성

## 라이선스

[MIT](LICENSE) - 자유롭게 사용 가능합니다.

---

<p align="center">
  Made with ❤️ by <a href="https://github.com/username">Your Name</a>
</p>
```

## 출력 형식

```
📄 README.md 생성 완료

생성된 섹션:
✅ 프로젝트 소개 (배지 포함)
✅ 목차
✅ 특징
✅ 설치 가이드
✅ 빠른 시작
✅ 사용법
✅ API 문서
✅ 설정
✅ 개발 가이드
✅ 기여 가이드
✅ 라이선스

자동 감지된 정보:
- 이름: my-project
- 버전: 1.0.0
- 라이선스: MIT
- 패키지 매니저: pnpm
- 테스트 프레임워크: Vitest
```

## 관련 명령어

- `/doc-api` - API 문서
- `/doc-changelog` - 변경 로그
- `/doc-contributing` - 기여 가이드
