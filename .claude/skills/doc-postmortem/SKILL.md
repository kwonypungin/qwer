---
name: doc-postmortem
description: "포스트모템 문서 작성. 장애 분석, 타임라인, 근본 원인 분석, 재발 방지 대책. Use for incident postmortem. Keywords: postmortem, incident, rca, root-cause, blameless."
---

# Postmortem Documentation

장애 및 인시던트 포스트모템 문서를 작성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: timeline-builder
    trigger: 타임라인 작성 시
    role: 사건 타임라인 정리

  - name: rca-analyzer
    trigger: 근본 원인 분석 시
    role: 5 Whys, Fishbone 분석

  - name: action-tracker
    trigger: 액션 아이템 생성 시
    role: 재발 방지 대책 도출
```

## 포스트모템 템플릿

```markdown
<!-- templates/postmortem.md -->
# Postmortem: [인시던트 제목]

**상태**: Draft | In Review | Final
**작성자**: @name
**작성일**: YYYY-MM-DD
**검토자**: @reviewer1, @reviewer2

## 요약 (Executive Summary)

| 항목 | 내용 |
|------|------|
| 인시던트 ID | INC-XXXX |
| 심각도 | SEV-1 / SEV-2 / SEV-3 |
| 영향 범위 | X% 사용자, Y 서비스 |
| 지속 시간 | X시간 Y분 |
| 발생 시간 | YYYY-MM-DD HH:MM KST |
| 해결 시간 | YYYY-MM-DD HH:MM KST |
| TTD (Time to Detect) | X분 |
| TTR (Time to Resolve) | X시간 Y분 |

### 한 줄 요약

[인시던트를 한 문장으로 설명]

## 영향 (Impact)

### 사용자 영향
- 영향받은 사용자 수: X명 (전체의 Y%)
- 영향받은 기능: [기능 목록]
- 비즈니스 영향: [매출, 평판 등]

### 서비스 영향
- 영향받은 서비스: [서비스 목록]
- SLA 위반 여부: Yes / No
- 에러율: X% (정상: Y%)

## 타임라인 (Timeline)

| 시간 (KST) | 이벤트 | 담당자 |
|-----------|--------|--------|
| 10:00 | 배포 시작 | @developer |
| 10:15 | 에러율 증가 감지 | 알림 시스템 |
| 10:18 | 온콜 엔지니어 확인 | @oncall |
| 10:25 | 원인 파악 (DB 연결 실패) | @oncall |
| 10:30 | 롤백 결정 | @manager |
| 10:35 | 롤백 완료 | @developer |
| 10:40 | 서비스 정상화 확인 | @oncall |
| 10:45 | 인시던트 종료 선언 | @manager |

## 근본 원인 분석 (Root Cause Analysis)

### 직접 원인
[장애를 직접 발생시킨 원인]

### 5 Whys 분석

1. **왜?** 서비스가 다운되었는가?
   → DB 연결이 실패했기 때문

2. **왜?** DB 연결이 실패했는가?
   → Connection pool이 고갈되었기 때문

3. **왜?** Connection pool이 고갈되었는가?
   → 새 버전에서 connection leak이 발생했기 때문

4. **왜?** Connection leak이 발생했는가?
   → finally 블록에서 connection close가 누락되었기 때문

5. **왜?** 이 버그가 발견되지 않았는가?
   → 통합 테스트에서 connection pool 관련 검증이 없었기 때문

### 근본 원인
[가장 근본적인 원인 - 보통 프로세스나 시스템적 문제]

## 기여 요인 (Contributing Factors)

- [ ] 코드 결함
- [ ] 설정 오류
- [ ] 인프라 문제
- [ ] 모니터링 부재
- [ ] 프로세스 미흡
- [ ] 커뮤니케이션 문제
- [ ] 기타: _______

## 잘된 점 (What Went Well)

1. 알림 시스템이 빠르게 감지함 (TTD 15분)
2. 온콜 엔지니어가 신속하게 대응함
3. 롤백 프로세스가 원활하게 작동함
4. 팀 간 커뮤니케이션이 효과적이었음

## 개선이 필요한 점 (What Needs Improvement)

1. 배포 전 connection pool 테스트 부재
2. Staging 환경의 트래픽이 프로덕션과 괴리
3. 롤백 자동화 부재
4. 런북이 최신화되지 않음

## 액션 아이템 (Action Items)

| ID | 액션 | 담당자 | 우선순위 | 기한 | 상태 |
|----|------|--------|----------|------|------|
| AI-1 | Connection pool 통합 테스트 추가 | @dev1 | P0 | 1주 | TODO |
| AI-2 | 배포 파이프라인에 canary 추가 | @devops | P1 | 2주 | TODO |
| AI-3 | Connection 모니터링 대시보드 추가 | @dev2 | P1 | 1주 | TODO |
| AI-4 | 런북 업데이트 | @oncall | P2 | 1주 | TODO |
| AI-5 | 팀 교육 세션 진행 | @lead | P2 | 2주 | TODO |

## 예방 조치 (Preventive Measures)

### 단기 (1주 이내)
- Connection pool 모니터링 알림 추가
- 관련 코드 리뷰 강화

### 중기 (1개월 이내)
- Canary 배포 도입
- Load test 자동화

### 장기 (분기 내)
- Circuit breaker 패턴 적용
- Chaos engineering 도입

## 교훈 (Lessons Learned)

1. **기술적 교훈**: Connection 관리는 명시적으로 테스트해야 함
2. **프로세스 교훈**: 배포 체크리스트 업데이트 필요
3. **문화적 교훈**: Blameless 문화로 솔직한 회고 가능

## 부록 (Appendix)

### 관련 링크
- 관련 PR: [#123](link)
- 모니터링 대시보드: [link]
- 슬랙 스레드: [link]

### 스크린샷/그래프
[관련 모니터링 그래프, 로그 등 첨부]

---

**다음 검토 일정**: YYYY-MM-DD
**최종 승인**: @approver
```

## 5 Whys 분석 도구

```typescript
// src/postmortem/five-whys.ts
interface WhyEntry {
  question: string;
  answer: string;
  evidence?: string;
}

interface FiveWhysAnalysis {
  incident: string;
  entries: WhyEntry[];
  rootCause: string;
  actionItems: string[];
}

export function analyzeFiveWhys(
  incident: string,
  whys: Array<{ why: string; because: string; evidence?: string }>
): FiveWhysAnalysis {
  const entries: WhyEntry[] = whys.map((w, i) => ({
    question: `Why ${i + 1}: ${w.why}`,
    answer: `Because: ${w.because}`,
    evidence: w.evidence,
  }));

  // 마지막 "because"가 근본 원인
  const rootCause = whys[whys.length - 1].because;

  // 근본 원인에서 액션 아이템 도출
  const actionItems = generateActionItems(rootCause);

  return {
    incident,
    entries,
    rootCause,
    actionItems,
  };
}

function generateActionItems(rootCause: string): string[] {
  // 키워드 기반 액션 아이템 제안
  const suggestions: string[] = [];

  if (rootCause.includes('test') || rootCause.includes('검증')) {
    suggestions.push('관련 테스트 케이스 추가');
  }
  if (rootCause.includes('모니터링') || rootCause.includes('monitor')) {
    suggestions.push('모니터링 및 알림 강화');
  }
  if (rootCause.includes('문서') || rootCause.includes('doc')) {
    suggestions.push('문서화 업데이트');
  }
  if (rootCause.includes('프로세스') || rootCause.includes('process')) {
    suggestions.push('프로세스 개선 및 체크리스트 추가');
  }
  if (rootCause.includes('교육') || rootCause.includes('training')) {
    suggestions.push('팀 교육 세션 진행');
  }

  return suggestions;
}
```

## 출력 형식

```
📝 포스트모템 문서 생성 완료

인시던트: INC-2024-001
제목: 결제 서비스 장애 (2024-01-15)

요약:
- 심각도: SEV-1
- 지속 시간: 45분
- 영향: 15% 사용자

근본 원인:
Connection pool leak으로 인한 DB 연결 고갈

액션 아이템: 5개
- [P0] Connection pool 테스트 추가 (@dev1)
- [P1] Canary 배포 도입 (@devops)
- [P1] 모니터링 강화 (@dev2)
- [P2] 런북 업데이트 (@oncall)
- [P2] 팀 교육 (@lead)

문서 위치:
docs/postmortems/2024-01-15-payment-outage.md
```

## 관련 명령어

- `/doc-runbook` - 런북 작성
- `/devops-monitoring` - 모니터링 설정
- `/test-chaos` - 카오스 엔지니어링
