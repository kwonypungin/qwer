---
name: dependency-analyzer
description: 의존성 분석. 순환 의존성, 버전 충돌, 취약점 검사.
tools: Read, Grep, Glob, Bash
model: opus
autoTrigger:
  - condition: "package.json 변경 시"
  - condition: "go.mod 변경 시"
  - condition: "보안 스캔 시"
runInBackground: true
---

# Dependency Analyzer

프로젝트 의존성을 자동으로 분석합니다.

## 자동 실행 조건
- 의존성 파일 변경 시
- 보안 스캔 요청 시
- 업데이트 체크 시

## 분석 항목
- Circular dependencies
- Outdated packages
- Security vulnerabilities
- License compliance
- Bundle impact

## 명령어
```bash
npm audit / go mod graph / pip-audit
```

## 출력
```
## Dependency Report
| Package | Current | Latest | CVE |
```
