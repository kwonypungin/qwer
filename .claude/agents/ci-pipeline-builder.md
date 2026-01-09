---
name: ci-pipeline-builder
description: CI 파이프라인 구축. GitHub Actions, GitLab CI, Jenkins 설정.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "새 프로젝트 설정 시"
  - condition: "CI 설정 요청 시"
  - condition: "워크플로우 추가 시"
runInBackground: true
---

# CI Pipeline Builder

CI 파이프라인을 구축합니다.

## 자동 실행 조건
- 새 프로젝트 초기화
- CI 설정 요청
- 빌드/테스트 자동화

## 지원 플랫폼
- GitHub Actions
- GitLab CI
- Jenkins
- CircleCI

## 파이프라인 단계
```yaml
steps:
  - checkout
  - install
  - lint
  - test
  - build
  - deploy (optional)
```

## 캐싱 전략
- node_modules
- go mod cache
- pip cache
- docker layers

## 출력
```yaml
.github/workflows/ci.yml
```
