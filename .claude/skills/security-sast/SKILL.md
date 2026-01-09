---
name: security-sast
description: "정적 애플리케이션 보안 테스트(SAST). 코드 취약점 스캔, 보안 패턴 분석, 자동 수정 제안. Use for static security analysis. Keywords: sast, security, static-analysis, vulnerability, code-scan."
---

# SAST (Static Application Security Testing)

소스 코드의 보안 취약점을 정적으로 분석합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: vulnerability-scanner
    trigger: 취약점 스캔 시
    role: 코드 보안 취약점 탐지

  - name: fix-suggester
    trigger: 수정 제안 시
    role: 취약점 수정 코드 제안

  - name: compliance-checker
    trigger: 컴플라이언스 검사 시
    role: OWASP, CWE 표준 준수 확인
```

## ESLint 보안 설정

```javascript
// .eslintrc.security.js
module.exports = {
  plugins: ['security', 'no-secrets', 'xss'],
  extends: ['plugin:security/recommended'],
  rules: {
    // 객체 인젝션
    'security/detect-object-injection': 'error',

    // 비리터럴 파일 시스템 작업
    'security/detect-non-literal-fs-filename': 'error',

    // 비리터럴 require
    'security/detect-non-literal-require': 'error',

    // eval 사용
    'security/detect-eval-with-expression': 'error',

    // 타이밍 공격
    'security/detect-possible-timing-attacks': 'warn',

    // 버퍼 noassert
    'security/detect-buffer-noassert': 'error',

    // 하드코딩된 시크릿
    'no-secrets/no-secrets': ['error', { tolerance: 4.5 }],

    // XSS
    'xss/no-mixed-html': 'error',
    'xss/no-location-href-assign': 'error',
  },
};
```

## Semgrep 규칙

```yaml
# semgrep/rules/custom-security.yaml
rules:
  - id: sql-injection
    patterns:
      - pattern-either:
          - pattern: $QUERY = `... ${$VAR} ...`
          - pattern: $QUERY = "..." + $VAR + "..."
      - metavariable-regex:
          metavariable: $QUERY
          regex: (?i)(SELECT|INSERT|UPDATE|DELETE|FROM|WHERE)
    message: "Potential SQL injection vulnerability"
    languages: [javascript, typescript]
    severity: ERROR

  - id: xss-innerHTML
    patterns:
      - pattern-either:
          - pattern: $EL.innerHTML = $VAR
          - pattern: dangerouslySetInnerHTML={{__html: $VAR}}
    message: "Potential XSS vulnerability via innerHTML"
    languages: [javascript, typescript, jsx, tsx]
    severity: ERROR

  - id: hardcoded-secret
    patterns:
      - pattern-either:
          - pattern: |
              $KEY = "..."
          - pattern: |
              const $KEY = '...'
      - metavariable-regex:
          metavariable: $KEY
          regex: (?i)(password|secret|api_key|apikey|token|credential)
      - metavariable-regex:
          metavariable: $VAL
          regex: .{8,}
    message: "Hardcoded secret detected"
    languages: [javascript, typescript, python, go]
    severity: ERROR

  - id: path-traversal
    patterns:
      - pattern-either:
          - pattern: fs.readFile($PATH, ...)
          - pattern: fs.readFileSync($PATH, ...)
      - pattern-not: fs.readFile("...", ...)
      - pattern-not: fs.readFileSync("...", ...)
    message: "Potential path traversal vulnerability"
    languages: [javascript, typescript]
    severity: WARNING

  - id: command-injection
    patterns:
      - pattern-either:
          - pattern: exec($CMD)
          - pattern: execSync($CMD)
          - pattern: spawn($CMD, ...)
      - pattern-not: exec("...")
      - pattern-not: execSync("...")
    message: "Potential command injection vulnerability"
    languages: [javascript, typescript]
    severity: ERROR
```

## 취약점 스캔 스크립트

```bash
#!/bin/bash
# scripts/security-scan.sh

echo "🔒 보안 스캔 시작..."

# ESLint 보안 검사
echo "📦 ESLint 보안 규칙 검사..."
npx eslint . --config .eslintrc.security.js --format json > reports/eslint-security.json 2>/dev/null || true

# Semgrep 스캔
echo "📦 Semgrep 스캔..."
if command -v semgrep &> /dev/null; then
    semgrep --config auto --config semgrep/rules/ --json > reports/semgrep.json 2>/dev/null || true
fi

# njsscan (Node.js 전용)
echo "📦 njsscan 스캔..."
if command -v njsscan &> /dev/null; then
    njsscan --json -o reports/njsscan.json . 2>/dev/null || true
fi

# Bandit (Python)
echo "📦 Bandit 스캔..."
if command -v bandit &> /dev/null; then
    bandit -r . -f json -o reports/bandit.json 2>/dev/null || true
fi

echo "✅ 보안 스캔 완료"
echo "📊 리포트: reports/"
```

## 출력 형식

```
🔒 SAST 스캔 완료

스캔 범위: src/, lib/, api/
스캔 시간: 45초

결과 요약:
┌───────────────┬───────┐
│ 심각도        │ 건수  │
├───────────────┼───────┤
│ 🔴 Critical   │ 1     │
│ 🟠 High       │ 3     │
│ 🟡 Medium     │ 8     │
│ 🟢 Low        │ 12    │
└───────────────┴───────┘

주요 취약점:
1. [CRITICAL] SQL Injection - src/api/users.ts:45
2. [HIGH] XSS via innerHTML - src/components/RichText.tsx:28
3. [HIGH] Hardcoded API Key - src/config/api.ts:12

권장 조치:
1. 파라미터화된 쿼리 사용
2. DOMPurify로 HTML 살균
3. 환경 변수로 시크릿 이동
```

## 관련 명령어

- `/security-scan` - 종합 보안 스캔
- `/security-dependency` - 의존성 스캔
- `/security-secrets` - 시크릿 탐지
