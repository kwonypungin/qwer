---
name: security-dependency
description: "의존성 취약점 스캔. npm audit, Snyk, OWASP Dependency-Check 지원. CVE 탐지, 업데이트 권장. Use for dependency scanning. Keywords: dependency, vulnerability, npm-audit, snyk, cve, sca."
---

# Dependency Security Scanning

프로젝트 의존성의 보안 취약점을 스캔하고 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: vulnerability-detector
    trigger: 취약점 탐지 시
    role: CVE 데이터베이스 기반 취약점 탐지

  - name: upgrade-advisor
    trigger: 업그레이드 권고 시
    role: 안전한 버전 업그레이드 경로 제안

  - name: license-checker
    trigger: 라이선스 검사 시
    role: 오픈소스 라이선스 호환성 검사
```

## npm audit

```json
// package.json scripts
{
  "scripts": {
    "audit": "npm audit",
    "audit:fix": "npm audit fix",
    "audit:ci": "npm audit --audit-level=high"
  }
}
```

## Snyk 설정

```yaml
# .snyk
version: v1.25.0
ignore:
  SNYK-JS-LODASH-590103:
    - '*':
        reason: 'Low severity, no direct exposure'
        expires: '2025-12-31T00:00:00.000Z'
patch: {}
```

## GitHub Actions

```yaml
# .github/workflows/security.yml
name: Security Scan

on:
  push:
    branches: [main]
  pull_request:
  schedule:
    - cron: '0 0 * * *'  # 매일 자정

jobs:
  dependency-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: '20'

      - name: Install dependencies
        run: npm ci

      - name: Run npm audit
        run: npm audit --audit-level=moderate
        continue-on-error: true

      - name: Run Snyk
        uses: snyk/actions/node@master
        env:
          SNYK_TOKEN: ${{ secrets.SNYK_TOKEN }}
        with:
          args: --severity-threshold=high

      - name: Upload Snyk results
        uses: github/codeql-action/upload-sarif@v2
        with:
          sarif_file: snyk.sarif

  license-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: npm ci
      - name: License check
        run: npx license-checker --onlyAllow 'MIT;ISC;Apache-2.0;BSD-2-Clause;BSD-3-Clause'
```

## 스캔 스크립트

```bash
#!/bin/bash
# scripts/dependency-scan.sh

echo "🔍 의존성 보안 스캔..."

# npm audit
echo "📦 npm audit..."
npm audit --json > reports/npm-audit.json 2>/dev/null

# 취약점 수 계산
CRITICAL=$(jq '.metadata.vulnerabilities.critical // 0' reports/npm-audit.json)
HIGH=$(jq '.metadata.vulnerabilities.high // 0' reports/npm-audit.json)

echo "Critical: $CRITICAL, High: $HIGH"

# Snyk (설치된 경우)
if command -v snyk &> /dev/null; then
    echo "📦 Snyk 스캔..."
    snyk test --json > reports/snyk.json 2>/dev/null || true
fi

# 라이선스 검사
echo "📦 라이선스 검사..."
npx license-checker --json > reports/licenses.json 2>/dev/null || true

echo "✅ 의존성 스캔 완료"
```

## 출력 형식

```
📦 의존성 보안 스캔 완료

총 패키지: 1,234개
취약 패키지: 15개

취약점 요약:
┌───────────────┬───────┐
│ 심각도        │ 건수  │
├───────────────┼───────┤
│ 🔴 Critical   │ 0     │
│ 🟠 High       │ 2     │
│ 🟡 Moderate   │ 8     │
│ 🟢 Low        │ 5     │
└───────────────┴───────┘

주요 취약점:
1. lodash@4.17.20 → CVE-2021-23337 (High)
   수정 버전: 4.17.21
2. axios@0.21.1 → CVE-2023-45857 (Moderate)
   수정 버전: 1.6.0

권장 조치:
npm audit fix --force
```

## 관련 명령어

- `/security-scan` - 종합 보안 스캔
- `/security-sast` - 정적 분석
- `/security-license` - 라이선스 검사
