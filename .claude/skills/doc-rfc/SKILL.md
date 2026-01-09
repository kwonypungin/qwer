---
name: doc-rfc
description: "RFC(Request for Comments) 문서 작성. 기술 제안서, 설계 문서, 의사결정 프로세스. Use for technical proposals. Keywords: rfc, proposal, design-doc, decision, review."
---

# RFC Documentation

기술 제안 및 설계 문서를 작성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: proposal-writer
    trigger: 제안서 작성 시
    role: RFC 구조화 및 초안 작성

  - name: alternatives-analyzer
    trigger: 대안 분석 시
    role: 기술 대안 비교 분석

  - name: review-coordinator
    trigger: 리뷰 진행 시
    role: RFC 리뷰 프로세스 관리
```

## RFC 템플릿

```markdown
<!-- templates/rfc-template.md -->
# RFC-XXXX: [제목]

- **상태**: Draft | In Review | Approved | Rejected | Deprecated
- **작성자**: @author
- **검토자**: @reviewer1, @reviewer2
- **작성일**: YYYY-MM-DD
- **승인일**: YYYY-MM-DD (승인 시)

## 목차

1. [요약](#요약)
2. [동기](#동기)
3. [제안](#제안)
4. [상세 설계](#상세-설계)
5. [대안 검토](#대안-검토)
6. [마이그레이션 전략](#마이그레이션-전략)
7. [보안 고려사항](#보안-고려사항)
8. [테스트 계획](#테스트-계획)
9. [타임라인](#타임라인)
10. [열린 질문](#열린-질문)
11. [참고 자료](#참고-자료)

---

## 요약

[제안하는 변경사항을 2-3문장으로 요약]

### 핵심 포인트

- 포인트 1
- 포인트 2
- 포인트 3

## 동기

### 현재 문제점

[현재 시스템의 문제점 또는 한계 설명]

1. **문제 1**: 설명
2. **문제 2**: 설명
3. **문제 3**: 설명

### 해결하고자 하는 것

[이 RFC가 해결하고자 하는 핵심 문제]

### 해결하지 않는 것 (Non-Goals)

[명시적으로 이 RFC의 범위에서 제외하는 것]

## 제안

### 개요

[제안하는 솔루션의 고수준 설명]

### 주요 변경사항

1. **변경 1**: 설명
2. **변경 2**: 설명
3. **변경 3**: 설명

### 다이어그램

```mermaid
graph TD
    A[현재 상태] --> B[제안 상태]
    B --> C[결과]
```

## 상세 설계

### API 변경

```typescript
// Before
interface OldInterface {
  // ...
}

// After
interface NewInterface {
  // ...
}
```

### 데이터 모델 변경

```sql
-- 새 테이블/컬럼
ALTER TABLE users ADD COLUMN new_field VARCHAR(255);
```

### 시퀀스 다이어그램

```mermaid
sequenceDiagram
    participant Client
    participant Server
    participant Database

    Client->>Server: Request
    Server->>Database: Query
    Database-->>Server: Result
    Server-->>Client: Response
```

## 대안 검토

### 대안 1: [대안 이름]

**설명**: [대안 설명]

**장점**:
- 장점 1
- 장점 2

**단점**:
- 단점 1
- 단점 2

**채택하지 않은 이유**: [이유 설명]

### 대안 2: [대안 이름]

[동일한 형식으로 작성]

### 비교 표

| 기준 | 제안 | 대안 1 | 대안 2 |
|------|------|--------|--------|
| 복잡도 | 중 | 높음 | 낮음 |
| 성능 | 좋음 | 보통 | 좋음 |
| 유지보수성 | 좋음 | 나쁨 | 보통 |
| 구현 비용 | 중 | 높음 | 낮음 |

## 마이그레이션 전략

### 단계별 계획

1. **Phase 1**: [설명]
   - 작업 내용
   - 예상 기간: X주

2. **Phase 2**: [설명]
   - 작업 내용
   - 예상 기간: X주

3. **Phase 3**: [설명]
   - 작업 내용
   - 예상 기간: X주

### 롤백 계획

[문제 발생 시 롤백 방법]

### 호환성

- **하위 호환성**: [설명]
- **상위 호환성**: [설명]

## 보안 고려사항

- [ ] 인증/인가 영향
- [ ] 데이터 프라이버시 영향
- [ ] API 보안
- [ ] 감사 로깅

[각 항목에 대한 상세 설명]

## 테스트 계획

### 단위 테스트

[테스트 범위 및 방법]

### 통합 테스트

[테스트 시나리오]

### 부하 테스트

[성능 요구사항 및 테스트 방법]

## 타임라인

| 마일스톤 | 날짜 | 담당자 |
|----------|------|--------|
| RFC 승인 | YYYY-MM-DD | Team |
| Phase 1 완료 | YYYY-MM-DD | @dev1 |
| Phase 2 완료 | YYYY-MM-DD | @dev2 |
| 전체 롤아웃 | YYYY-MM-DD | Team |

## 열린 질문

- [ ] 질문 1: [답변 대기]
- [ ] 질문 2: [답변 대기]
- [x] 질문 3: [해결됨 - 답변 내용]

## 참고 자료

- [관련 문서 1](link)
- [관련 RFC](link)
- [외부 자료](link)

---

## 변경 이력

| 버전 | 날짜 | 작성자 | 변경 내용 |
|------|------|--------|-----------|
| 1.0 | YYYY-MM-DD | @author | 초안 작성 |
| 1.1 | YYYY-MM-DD | @author | 리뷰 반영 |

## 승인

- [ ] @reviewer1 - 승인/반려/보류
- [ ] @reviewer2 - 승인/반려/보류
- [ ] @lead - 최종 승인
```

## RFC 생성 스크립트

```bash
#!/bin/bash
# scripts/new-rfc.sh

TITLE=$1
AUTHOR=${2:-$(git config user.name)}
DATE=$(date +%Y-%m-%d)

if [ -z "$TITLE" ]; then
  echo "Usage: new-rfc.sh <title> [author]"
  exit 1
fi

# RFC 번호 자동 생성
LAST_RFC=$(ls docs/rfcs/ 2>/dev/null | grep -oP 'RFC-\K\d+' | sort -n | tail -1)
NEXT_RFC=$(printf "%04d" $((${LAST_RFC:-0} + 1)))

# 파일명 생성
FILENAME="RFC-${NEXT_RFC}-$(echo "$TITLE" | tr ' ' '-' | tr '[:upper:]' '[:lower:]').md"
FILEPATH="docs/rfcs/${FILENAME}"

# 디렉토리 생성
mkdir -p docs/rfcs

# 템플릿 복사 및 대체
sed -e "s/RFC-XXXX/RFC-${NEXT_RFC}/g" \
    -e "s/\[제목\]/${TITLE}/g" \
    -e "s/@author/@${AUTHOR}/g" \
    -e "s/YYYY-MM-DD/${DATE}/g" \
    templates/rfc-template.md > "$FILEPATH"

echo "✅ Created: $FILEPATH"
echo ""
echo "Next steps:"
echo "1. Edit the RFC: $FILEPATH"
echo "2. Submit for review: git add $FILEPATH && git commit"
echo "3. Create PR for review"
```

## 출력 형식

```
📋 RFC 문서 생성 완료

RFC 번호: RFC-0042
제목: 마이크로서비스 아키텍처 전환

구조:
├── 요약
├── 동기 (문제점, 목표)
├── 제안 (설계 상세)
├── 대안 검토 (3개 대안)
├── 마이그레이션 전략
├── 보안 고려사항
├── 테스트 계획
└── 타임라인

파일 위치:
docs/rfcs/RFC-0042-microservices-migration.md

다음 단계:
1. RFC 내용 작성
2. 팀 리뷰 요청
3. 피드백 반영
4. 최종 승인
```

## 관련 명령어

- `/architecture-decision` - ADR 작성
- `/doc-architecture` - 아키텍처 문서
- `/architecture-review` - 아키텍처 리뷰
