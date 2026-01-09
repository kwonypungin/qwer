---
name: collab-learn
description: "학습 포인트 기록 (Boris의 CLAUDE.md 축적 방식)"
arguments:
  - name: lesson
    description: "학습 내용"
    required: true
---

# /collab-learn - 학습 기록

## 사용법

```bash
/collab-learn "AI가 null 체크를 자주 빠뜨림 - 항상 null 가능성 명시 요청"
```

## 기록 형식

```markdown
## [2026-01-10 07:45:00] Manual Learning

### 카테고리
code-quality

### 상황
AI가 null 체크를 자주 빠뜨림

### 교훈
항상 null 가능성 명시 요청

### 적용 규칙
모든 함수 파라미터에 대해 "null/undefined 가능성 고려" 프롬프트 추가

### 관련 에이전트
- coder (primary)
- architect (review)
```

## 저장 위치

```
.collab/learnings.md
```

## 자동 주입

```yaml
# 모든 AI 호출 시 learnings.md 내용 주입
injection:
  trigger: "on_agent_start"
  content: |
    ## 팀 학습 기록 (반드시 참고)
    
    $LEARNINGS_CONTENT
    
    위 학습 내용을 이번 작업에 적용하세요.
```

## 카테고리

```yaml
categories:
  - code-quality      # 코드 품질
  - security          # 보안
  - performance       # 성능
  - testing           # 테스트
  - architecture      # 아키텍처
  - workflow          # 워크플로우
  - communication     # AI 간 소통
```
