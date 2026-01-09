---
name: security-scan
description: "보안 스캔 및 취약점 분석. SAST, 의존성 스캔, 시크릿 탐지, OWASP 검사. Use for security scanning, vulnerability detection. Keywords: security, scan, vulnerability, sast, dependency, secrets, owasp."
---

# Security Scan

종합적인 보안 스캔을 수행하여 취약점을 식별합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: vulnerability-scanner
    trigger: 취약점 스캔 시
    role: 코드 및 의존성 취약점 스캔

  - name: secret-detector
    trigger: 시크릿 탐지 시
    role: 하드코딩된 시크릿 및 자격증명 탐지

  - name: security-reporter
    trigger: 리포트 생성 시
    role: 보안 리포트 생성 및 권장사항 제시
```

## 스캔 유형

### 1. SAST (Static Application Security Testing)

```yaml
# ESLint 보안 규칙
eslintSecurityConfig:
  plugins:
    - security
    - no-secrets
  rules:
    security/detect-object-injection: warn
    security/detect-non-literal-fs-filename: error
    security/detect-non-literal-require: error
    security/detect-eval-with-expression: error
    security/detect-possible-timing-attacks: warn
    security/detect-buffer-noassert: error
    no-secrets/no-secrets: error
```

```typescript
// security-rules.ts
const securityChecks = {
  sqlInjection: {
    pattern: /\$\{.*\}.*(?:SELECT|INSERT|UPDATE|DELETE)/i,
    severity: 'critical',
    message: 'Potential SQL injection vulnerability',
  },

  xss: {
    pattern: /innerHTML\s*=|dangerouslySetInnerHTML/,
    severity: 'high',
    message: 'Potential XSS vulnerability',
  },

  pathTraversal: {
    pattern: /\.\.\/|\.\.\\\\|%2e%2e/i,
    severity: 'high',
    message: 'Potential path traversal',
  },

  hardcodedSecrets: {
    pattern: /(?:password|secret|api[_-]?key|token)\s*[:=]\s*['"][^'"]{8,}['"]/i,
    severity: 'critical',
    message: 'Hardcoded secret detected',
  },
};
```

### 2. 의존성 취약점 스캔

```bash
# npm audit
npm audit --audit-level=moderate

# Snyk
snyk test --severity-threshold=high

# OWASP Dependency-Check
dependency-check --project "MyApp" --scan ./
```

```yaml
# GitHub Actions 의존성 스캔
jobs:
  dependency-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Run npm audit
        run: npm audit --audit-level=high

      - name: Run Snyk
        uses: snyk/actions/node@master
        env:
          SNYK_TOKEN: ${{ secrets.SNYK_TOKEN }}

      - name: Upload Snyk report
        uses: github/codeql-action/upload-sarif@v2
        with:
          sarif_file: snyk.sarif
```

### 3. 시크릿 탐지

```yaml
# gitleaks 설정
# .gitleaks.toml
[extend]
useDefault = true

[[rules]]
id = "aws-access-key"
description = "AWS Access Key"
regex = '''AKIA[0-9A-Z]{16}'''
tags = ["aws", "credentials"]

[[rules]]
id = "private-key"
description = "Private Key"
regex = '''-----BEGIN (?:RSA |EC |DSA )?PRIVATE KEY-----'''
tags = ["key", "credentials"]

[[rules]]
id = "jwt"
description = "JWT Token"
regex = '''eyJ[A-Za-z0-9-_]+\.eyJ[A-Za-z0-9-_]+\.[A-Za-z0-9-_.+/]*'''
tags = ["jwt", "token"]

[allowlist]
paths = [
  '''.*test.*''',
  '''.*\.example''',
]
```

### 4. OWASP Top 10 검사

```yaml
owaspChecklist:
  A01_BrokenAccessControl:
    checks:
      - "인증 없는 API 엔드포인트"
      - "수평적 권한 상승"
      - "CORS 설정 오류"

  A02_CryptographicFailures:
    checks:
      - "약한 암호화 알고리즘 (MD5, SHA1)"
      - "하드코딩된 암호화 키"
      - "평문 데이터 전송"

  A03_Injection:
    checks:
      - "SQL 인젝션"
      - "NoSQL 인젝션"
      - "명령어 인젝션"
      - "LDAP 인젝션"

  A04_InsecureDesign:
    checks:
      - "Rate limiting 미적용"
      - "입력 검증 부재"
      - "비즈니스 로직 결함"

  A05_SecurityMisconfiguration:
    checks:
      - "디버그 모드 활성화"
      - "기본 자격증명"
      - "불필요한 기능 활성화"

  A06_VulnerableComponents:
    checks:
      - "알려진 취약 의존성"
      - "미지원 버전 사용"

  A07_AuthenticationFailures:
    checks:
      - "약한 비밀번호 정책"
      - "무차별 대입 공격 방어 미흡"
      - "세션 관리 취약점"

  A08_IntegrityFailures:
    checks:
      - "신뢰할 수 없는 소스의 코드"
      - "무결성 검증 미흡"

  A09_Logging:
    checks:
      - "민감 정보 로깅"
      - "감사 로그 미흡"

  A10_SSRF:
    checks:
      - "서버 측 요청 위조"
      - "URL 검증 미흡"
```

## 스캔 결과 형식

```yaml
securityScanResults:
  summary:
    critical: 2
    high: 5
    medium: 12
    low: 23
    informational: 8

  findings:
    - id: "SEC-001"
      severity: critical
      category: "Injection"
      title: "SQL Injection in user search"
      file: "src/api/users.ts"
      line: 45
      code: |
        const query = `SELECT * FROM users WHERE name = '${name}'`;
      remediation: |
        Use parameterized queries:
        ```typescript
        const query = 'SELECT * FROM users WHERE name = $1';
        const result = await db.query(query, [name]);
        ```

    - id: "SEC-002"
      severity: critical
      category: "Secrets"
      title: "Hardcoded API key"
      file: "src/config/api.ts"
      line: 12
      code: |
        const API_KEY = 'sk_live_abc123xyz789';
      remediation: |
        Use environment variables:
        ```typescript
        const API_KEY = process.env.API_KEY;
        ```

    - id: "SEC-003"
      severity: high
      category: "XSS"
      title: "Unsafe innerHTML usage"
      file: "src/components/RichText.tsx"
      line: 28
      remediation: "Use DOMPurify to sanitize HTML"
```

## 출력 형식

```
🔒 보안 스캔 완료

스캔 범위: src/, api/, config/
스캔 시간: 2분 35초

결과 요약:
┌───────────────┬───────┐
│ 심각도        │ 건수  │
├───────────────┼───────┤
│ 🔴 Critical   │ 2     │
│ 🟠 High       │ 5     │
│ 🟡 Medium     │ 12    │
│ 🟢 Low        │ 23    │
│ ℹ️ Info       │ 8     │
└───────────────┴───────┘

Critical 취약점:
1. [SEC-001] SQL Injection - src/api/users.ts:45
2. [SEC-002] Hardcoded API Key - src/config/api.ts:12

의존성 취약점:
- lodash: CVE-2021-23337 (High)
- axios: CVE-2023-45857 (Medium)

시크릿 탐지:
- API 키 노출: 1건
- JWT 토큰: 2건 (테스트 파일)

OWASP Top 10:
✅ A01: Access Control - 통과
❌ A03: Injection - 2건 발견
⚠️ A06: Vulnerable Components - 2건 발견

권장 조치:
1. [긴급] SQL 인젝션 수정
2. [긴급] 하드코딩된 시크릿 제거
3. [높음] 취약한 패키지 업데이트

생성된 파일:
- reports/security-scan.html
- reports/security-scan.json
- reports/sarif/results.sarif
```

## 훅 연동

```json
{
  "hooks": {
    "PreToolCall": [
      {
        "matcher": "Bash:git commit",
        "command": "gitleaks detect --source . --verbose"
      }
    ],
    "PostToolCall": [
      {
        "matcher": "Write:**/*.ts",
        "command": "npx eslint --plugin security"
      }
    ]
  }
}
```

## 관련 명령어

- `/security-sast` - 정적 분석
- `/security-dependency` - 의존성 스캔
- `/security-secrets` - 시크릿 탐지
