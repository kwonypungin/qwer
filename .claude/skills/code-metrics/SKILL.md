---
name: code-metrics
description: "코드 메트릭 수집 및 대시보드. LOC, 커버리지, 기술 부채, 품질 게이트. Use for metrics collection, quality dashboard. Keywords: metrics, loc, coverage, debt, quality-gate, dashboard."
---

# Code Metrics

프로젝트 코드 메트릭을 수집하고 대시보드를 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: metrics-collector
    trigger: 메트릭 수집 시
    role: 다양한 코드 메트릭 수집

  - name: trend-analyzer
    trigger: 트렌드 분석 시
    role: 시간별 메트릭 변화 분석

  - name: quality-gate-checker
    trigger: 품질 게이트 검증 시
    role: 메트릭 임계값 검증
```

## 메트릭 카테고리

### 1. 크기 메트릭

```yaml
sizeMetrics:
  linesOfCode:
    total: 25000
    source: 20000
    comments: 3500
    blank: 1500

  files:
    total: 180
    source: 150
    test: 30

  modules:
    total: 12
    avgFilesPerModule: 15

  byLanguage:
    - language: TypeScript
      loc: 18000
      percentage: 72%
    - language: JavaScript
      loc: 5000
      percentage: 20%
    - language: CSS
      loc: 2000
      percentage: 8%
```

### 2. 복잡도 메트릭

```yaml
complexityMetrics:
  cyclomatic:
    average: 8.5
    max: 45
    distribution:
      low: 350      # 1-10
      moderate: 45  # 11-20
      high: 12      # 21-50
      veryHigh: 3   # 50+

  cognitive:
    average: 10.2
    max: 52

  halstead:
    volume: 45000
    difficulty: 25
    effort: 1125000
```

### 3. 품질 메트릭

```yaml
qualityMetrics:
  maintainability:
    index: 75  # 0-100
    rating: B

  reliability:
    bugs: 12
    rating: B

  security:
    vulnerabilities: 2
    hotspots: 8
    rating: C

  coverage:
    line: 78%
    branch: 65%
    function: 82%

  duplication:
    ratio: 3.5%
    blocks: 45
    lines: 680

  technicalDebt:
    totalDays: 15
    ratio: 2.5%
    rating: B
```

### 4. 의존성 메트릭

```yaml
dependencyMetrics:
  external:
    total: 45
    production: 30
    development: 15

  internal:
    avgDependencies: 4.2
    maxDependencies: 12
    circularDependencies: 2

  coupling:
    afferent: 8.5   # 들어오는 평균
    efferent: 5.2   # 나가는 평균
    instability: 0.38
```

### 5. 테스트 메트릭

```yaml
testMetrics:
  coverage:
    statements: 78%
    branches: 65%
    functions: 82%
    lines: 78%

  tests:
    total: 450
    passed: 445
    failed: 3
    skipped: 2

  execution:
    duration: 45s
    avgPerTest: 100ms

  types:
    unit: 380
    integration: 50
    e2e: 20
```

## 품질 게이트

```yaml
qualityGate:
  status: PASSED  # PASSED | WARNING | FAILED

  conditions:
    - metric: coverage
      operator: '>='
      threshold: 80%
      actual: 78%
      status: WARNING

    - metric: duplicatedLines
      operator: '<'
      threshold: 5%
      actual: 3.5%
      status: PASSED

    - metric: newBugs
      operator: '='
      threshold: 0
      actual: 0
      status: PASSED

    - metric: securityHotspots
      operator: '<='
      threshold: 5
      actual: 8
      status: FAILED

    - metric: maintainabilityRating
      operator: '>='
      threshold: B
      actual: B
      status: PASSED
```

## 트렌드 분석

```yaml
trends:
  period: last30days

  coverage:
    current: 78%
    previous: 75%
    change: +3%
    trend: improving

  technicalDebt:
    current: 15d
    previous: 18d
    change: -3d
    trend: improving

  bugs:
    current: 12
    previous: 8
    change: +4
    trend: degrading

  codeSmells:
    current: 45
    previous: 52
    change: -7
    trend: improving
```

## 대시보드 출력

```markdown
# 코드 메트릭 대시보드

## 요약

| 메트릭 | 값 | 등급 | 트렌드 |
|--------|-----|------|--------|
| 유지보수성 | 75 | B | ↑ |
| 신뢰성 | 88 | A | → |
| 보안 | 65 | C | ↓ |
| 커버리지 | 78% | B | ↑ |

## 품질 게이트: ⚠️ WARNING

- ✅ 중복률 < 5%
- ✅ 새로운 버그 = 0
- ⚠️ 커버리지 >= 80% (actual: 78%)
- ❌ 보안 핫스팟 <= 5 (actual: 8)

## 핵심 지표

```
커버리지  ████████░░ 78%
중복률    ██░░░░░░░░ 3.5%
기술부채  ███░░░░░░░ 15일
```

## 30일 트렌드

```
커버리지: 75% → 78% (+3%) ↑
기술부채: 18d → 15d (-3d) ↑
버그: 8 → 12 (+4) ↓
```
```

## 출력 형식

```
📊 코드 메트릭 수집 완료

프로젝트: my-project
분석일: 2025-01-10

크기:
- LOC: 25,000
- 파일: 180개
- 모듈: 12개

품질:
- 유지보수성: B (75/100)
- 커버리지: 78%
- 중복률: 3.5%
- 기술부채: 15일

품질 게이트: ⚠️ WARNING
- ✅ 3/5 조건 통과
- ⚠️ 1/5 경고
- ❌ 1/5 실패

트렌드 (30일):
↑ 커버리지 +3%
↑ 기술부채 -3일
↓ 버그 +4개

생성된 파일:
- reports/metrics-dashboard.md
- reports/metrics.json
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:npm test",
        "command": "node scripts/collect-metrics.js"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-coverage` - 커버리지 상세
- `/code-complexity` - 복잡도 분석
- `/test-unit` - 단위 테스트 실행
