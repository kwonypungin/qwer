# .collab - 4-AI 협업 시스템 데이터

## 개요

이 디렉토리는 4-AI 협업 시스템의 상태, 컨텍스트, 학습 기록을 저장합니다.

## 구조

```
.collab/
├── README.md           # 이 파일
├── learnings.md        # 팀 학습 기록 (축적)
├── sessions/           # 세션별 데이터
│   └── dev_YYYYMMDD_HHMMSS/
│       ├── context.yaml    # 전체 컨텍스트
│       ├── state.yaml      # 현재 상태
│       ├── history.log     # 작업 히스토리
│       ├── decisions.yaml  # 결정 사항
│       └── artifacts/      # 산출물
└── templates/          # 템플릿
```

## 관련 명령어

```bash
/개발시작 "작업 설명"    # 4-AI 협업 시작
/개발상태               # 현재 상태 확인
/개발완료               # 검증 후 커밋/PR
/개발학습 "교훈"        # 학습 포인트 기록
```

## AI 역할

| AI | 모델 | 역할 |
|----|------|------|
| 조사자 | Gemini 3 Pro High | 기술 조사, 문서 분석 |
| 설계자 | Claude Opus 4.5 | 아키텍처 설계, 코드 리뷰 |
| 개발자 | GPT 5.2 Codex | 코드 구현 |
| 검증자 | Gemini 3 Flash | 테스트, 검증 |

## 참고

- skill 정의: `.claude/skills/multi-ai-collab/`
- 커맨드 정의: `.claude/commands/개발*.md`
