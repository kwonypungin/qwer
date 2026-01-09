---
name: architecture-decision
description: "ADR(Architecture Decision Record) 작성. 아키텍처 결정 문서화, 대안 분석, 트레이드오프 기록. Use for ADR, architecture decisions, trade-off analysis. Keywords: adr, decision, record, trade-off, alternatives, rationale, consequences."
---

# Architecture Decision Record

아키텍처 결정을 체계적으로 문서화하는 ADR을 작성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: decision-analyzer
    trigger: 결정 분석 시
    role: 대안 분석, 트레이드오프 평가

  - name: adr-formatter
    trigger: ADR 문서화 시
    role: ADR 템플릿에 맞춘 문서 생성
```

## 실행 컨텍스트

### 자동 로드 파일
- `docs/adr/` - 기존 ADR 목록
- `conductor/tech-stack.md` - 현재 기술 스택

## ADR 템플릿

### 표준 ADR 형식

```markdown
# ADR-NNNN: [제목]

## 상태

[Proposed | Accepted | Deprecated | Superseded by ADR-XXXX]

## 컨텍스트

[이 결정이 필요한 배경과 문제 상황 설명]

## 결정

[선택한 솔루션과 그 이유]

## 대안

### 대안 1: [이름]
- **설명**: ...
- **장점**: ...
- **단점**: ...
- **제외 이유**: ...

### 대안 2: [이름]
- **설명**: ...
- **장점**: ...
- **단점**: ...
- **제외 이유**: ...

## 결과

### 긍정적
- ...

### 부정적
- ...

### 리스크
- ...

## 참고 자료

- [링크 1]
- [링크 2]
```

## 실제 ADR 예시

```markdown
# ADR-0001: 상태 관리 라이브러리 선택

## 상태

Accepted

## 컨텍스트

프론트엔드 애플리케이션의 복잡한 상태 관리가 필요합니다.
현재 컴포넌트 간 props drilling이 심화되고 있으며,
서버 상태와 클라이언트 상태의 분리가 필요합니다.

요구사항:
- 서버 상태 캐싱 및 동기화
- 클라이언트 상태 관리
- DevTools 지원
- TypeScript 지원
- 작은 번들 사이즈

## 결정

**서버 상태**: TanStack Query (React Query)
**클라이언트 상태**: Zustand

### 근거

1. **관심사 분리**: 서버 상태와 클라이언트 상태를 명확히 분리
2. **캐싱**: TanStack Query의 강력한 캐싱 전략
3. **단순성**: Zustand의 간결한 API
4. **번들 사이즈**: 두 라이브러리 합계 ~15KB (gzipped)
5. **생태계**: 둘 다 활발한 커뮤니티와 유지보수

## 대안

### 대안 1: Redux Toolkit + RTK Query
- **장점**: 올인원 솔루션, 큰 생태계
- **단점**: 보일러플레이트, 학습 곡선
- **제외 이유**: 프로젝트 규모 대비 과도한 복잡성

### 대안 2: Jotai
- **장점**: 원자 단위 상태, 작은 번들
- **단점**: 서버 상태 관리 별도 필요
- **제외 이유**: Zustand와 유사하나 팀 친숙도 낮음

### 대안 3: Recoil
- **장점**: Facebook 지원, 원자 모델
- **단점**: 실험적 API, 불확실한 미래
- **제외 이유**: 안정성 우려

## 결과

### 긍정적
- 코드 복잡도 30% 감소 예상
- 서버 요청 50% 감소 (캐싱)
- 명확한 상태 흐름
- 쉬운 테스트

### 부정적
- 두 라이브러리 학습 필요
- 마이그레이션 비용 (2주)

### 리스크
- 라이브러리 메인테이너 이탈 시 대응 필요
- 완화: 인기 라이브러리, 커뮤니티 포크 가능

## 참고 자료

- https://tanstack.com/query
- https://zustand-demo.pmnd.rs/
- https://www.robinwieruch.de/react-state-management-libraries/
```

## ADR 인덱스 자동 생성

```markdown
# Architecture Decision Records

| ID | 제목 | 상태 | 날짜 |
|----|------|------|------|
| ADR-0001 | 상태 관리 라이브러리 선택 | Accepted | 2025-01-10 |
| ADR-0002 | 데이터베이스 선택 | Accepted | 2025-01-08 |
| ADR-0003 | 인증 전략 | Proposed | 2025-01-15 |
| ADR-0004 | 마이크로서비스 분리 | Superseded by ADR-0007 | 2024-12-01 |
```

## 출력 형식

```
📝 ADR 작성 완료

파일: docs/adr/ADR-0005-api-versioning-strategy.md

요약:
- 제목: API 버전 관리 전략
- 상태: Proposed
- 결정: URL Path Versioning
- 대안 분석: 3개
- 트레이드오프: 2 긍정, 1 부정

다음 단계:
1. 팀 리뷰 진행
2. 상태를 'Accepted'로 변경
3. 구현 시작

관련 ADR:
- ADR-0002: API 설계 원칙
- ADR-0003: 하위 호환성 정책
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/adr/*.md",
        "command": "node scripts/update-adr-index.js"
      }
    ]
  }
}
```

## 관련 명령어

- `/architecture-analyzer` - 아키텍처 분석
- `/doc-architecture` - 아키텍처 문서
- `/architecture-review` - 아키텍처 리뷰
