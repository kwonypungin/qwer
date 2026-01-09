---
name: code-analyzer
description: "코드 정적 분석 도구. AST 분석, 패턴 감지, 코드 품질 측정. Use for static analysis, pattern detection, code quality metrics. Keywords: analyze, ast, pattern, quality, lint, static-analysis."
---

# Code Analyzer

코드 정적 분석을 수행하여 품질 문제와 개선점을 식별합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: ast-parser
    trigger: 코드 분석 시
    role: Abstract Syntax Tree 파싱 및 분석

  - name: pattern-detector
    trigger: 패턴 분석 시
    role: 코드 패턴 및 안티패턴 감지

  - name: quality-scorer
    trigger: 품질 점수 계산 시
    role: 코드 품질 메트릭 계산
```

## 실행 컨텍스트

### 자동 로드 파일

- `conductor/code_styleguides/` - 코드 스타일 가이드
- `.eslintrc.*` / `biome.json` - 린터 설정

## 분석 항목

### 1. AST 기반 분석

```typescript
interface ASTAnalysis {
  imports: {
    path: string;
    specifiers: string[];
    type: 'named' | 'default' | 'namespace';
  }[];

  exports: {
    name: string;
    type: 'function' | 'class' | 'variable' | 'type';
  }[];

  functions: {
    name: string;
    params: number;
    complexity: number;
    loc: number;
  }[];

  classes: {
    name: string;
    methods: number;
    properties: number;
    inheritance: string[];
  }[];
}
```

### 2. 코드 품질 메트릭

```yaml
metrics:
  maintainability:
    maintainabilityIndex: 75  # 0-100
    technicalDebtRatio: 5%

  complexity:
    averageCyclomaticComplexity: 8
    maxCyclomaticComplexity: 25
    cognitiveComplexity: 12

  size:
    linesOfCode: 15000
    linesOfComments: 2000
    blankLines: 1500
    commentRatio: 13%

  duplication:
    duplicatedLines: 450
    duplicatedBlocks: 12
    duplicationRatio: 3%
```

### 3. 패턴 감지

```yaml
patterns:
  detected:
    - name: Singleton
      files: [src/config/Database.ts]
      confidence: high

    - name: Factory
      files: [src/factories/]
      confidence: high

    - name: Observer
      files: [src/events/EventEmitter.ts]
      confidence: medium

antiPatterns:
  detected:
    - name: God Class
      file: src/services/MainService.ts
      metrics:
        methods: 45
        loc: 1200
      severity: high

    - name: Feature Envy
      file: src/utils/orderHelpers.ts
      description: Order 도메인 로직이 유틸에 존재
      severity: medium

    - name: Long Parameter List
      file: src/api/createOrder.ts
      params: 8
      severity: low
```

### 4. 코드 스멜 탐지

```yaml
codeSmells:
  - type: LongMethod
    threshold: 50 lines
    found:
      - file: src/services/OrderService.ts
        method: processOrder
        lines: 120

  - type: LargeClass
    threshold: 500 lines
    found:
      - file: src/models/User.ts
        lines: 680

  - type: DeadCode
    found:
      - file: src/utils/deprecated.ts
        functions: [oldHelper, legacyFormat]

  - type: MagicNumbers
    found:
      - file: src/pricing/calculator.ts
        line: 45
        value: 0.15
```

### 5. 의존성 분석

```yaml
dependencies:
  external:
    total: 45
    production: 30
    development: 15
    outdated: 8
    vulnerable: 2

  internal:
    circularDependencies:
      - [moduleA, moduleB, moduleA]
    unusedExports: 12
    orphanFiles: 3
```

## 분석 보고서

```markdown
# 코드 분석 보고서

## 요약

| 메트릭 | 값 | 상태 |
|--------|-----|------|
| 유지보수성 | 75/100 | ⚠️ |
| 평균 복잡도 | 8 | ✅ |
| 중복률 | 3% | ✅ |
| 테스트 커버리지 | 72% | ⚠️ |

## 주요 발견

### Critical
1. God Class: MainService.ts (45 메서드)
2. 순환 참조: moduleA ↔ moduleB

### Warning
1. Long Method: processOrder (120줄)
2. 매직 넘버: 8개 발견

### Suggestions
1. MainService 분할 권장
2. 상수 파일 분리
```

## 출력 형식

```
📊 코드 분석 완료

대상: src/ (156 파일)

품질 점수: 75/100

메트릭:
- LOC: 15,000
- 평균 복잡도: 8
- 중복률: 3%
- 주석 비율: 13%

발견 사항:
❌ Critical: 2건
⚠️ Warning: 5건
💡 Suggestion: 8건

핫스팟:
1. MainService.ts (복잡도: 25)
2. orderHelpers.ts (Feature Envy)
3. deprecated.ts (Dead Code)

생성된 파일:
- reports/code-analysis.md
- reports/code-analysis.json
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Edit|Write",
        "command": "echo 'Code change detected'"
      }
    ]
  }
}
```

## 관련 명령어

- `/code-complexity` - 복잡도 상세 분석
- `/code-duplicate` - 중복 코드 분석
- `/code-smell` - 코드 스멜 분석
