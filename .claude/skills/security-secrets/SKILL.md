---
name: security-secrets
description: "시크릿 탐지 및 관리. Gitleaks, TruffleHog로 하드코딩된 자격증명 탐지. 시크릿 관리 가이드. Use for secret detection. Keywords: secrets, credentials, gitleaks, trufflehog, api-key, password."
---

# Secret Detection

하드코딩된 시크릿과 자격증명을 탐지하고 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: secret-scanner
    trigger: 시크릿 스캔 시
    role: 하드코딩된 시크릿 탐지

  - name: rotation-advisor
    trigger: 로테이션 권고 시
    role: 노출된 시크릿 로테이션 가이드

  - name: vault-integrator
    trigger: Vault 통합 시
    role: HashiCorp Vault 연동 설정
```

## Gitleaks 설정

```toml
# .gitleaks.toml
title = "Gitleaks Config"

[extend]
useDefault = true

[[rules]]
id = "aws-access-key"
description = "AWS Access Key ID"
regex = '''AKIA[0-9A-Z]{16}'''
tags = ["aws", "credentials"]

[[rules]]
id = "aws-secret-key"
description = "AWS Secret Access Key"
regex = '''(?i)aws_secret_access_key\s*=\s*['\"]?[A-Za-z0-9/+=]{40}['\"]?'''
tags = ["aws", "credentials"]

[[rules]]
id = "github-token"
description = "GitHub Token"
regex = '''gh[pousr]_[A-Za-z0-9_]{36,255}'''
tags = ["github", "token"]

[[rules]]
id = "private-key"
description = "Private Key"
regex = '''-----BEGIN (?:RSA |EC |DSA |OPENSSH )?PRIVATE KEY-----'''
tags = ["key", "private"]

[[rules]]
id = "jwt-token"
description = "JWT Token"
regex = '''eyJ[A-Za-z0-9-_]+\.eyJ[A-Za-z0-9-_]+\.[A-Za-z0-9-_.+/]*'''
tags = ["jwt", "token"]

[[rules]]
id = "generic-api-key"
description = "Generic API Key"
regex = '''(?i)(api[_-]?key|apikey)\s*[:=]\s*['\"][A-Za-z0-9-_]{20,}['\"]'''
tags = ["api", "key"]

[[rules]]
id = "database-url"
description = "Database Connection String"
regex = '''(?i)(postgres|mysql|mongodb|redis):\/\/[^:]+:[^@]+@'''
tags = ["database", "credentials"]

[allowlist]
description = "Allowlisted files and patterns"
paths = [
    '''.*_test\.go''',
    '''.*\.test\.(ts|js)''',
    '''.*\.example''',
    '''.*\.sample''',
    '''.*fixture.*''',
]
regexes = [
    '''EXAMPLE_.*''',
    '''DUMMY_.*''',
    '''test[_-]?token''',
]
```

## Pre-commit Hook

```yaml
# .pre-commit-config.yaml
repos:
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.18.0
    hooks:
      - id: gitleaks
        name: Detect secrets
        entry: gitleaks protect --staged --verbose
        language: golang
        pass_filenames: false

  - repo: https://github.com/trufflesecurity/trufflehog
    rev: v3.63.0
    hooks:
      - id: trufflehog
        name: TruffleHog
        entry: trufflehog filesystem --only-verified --fail
        language: golang
```

## GitHub Actions

```yaml
# .github/workflows/secrets-scan.yml
name: Secret Scan

on:
  push:
    branches: [main, develop]
  pull_request:

jobs:
  gitleaks:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0

      - name: Run Gitleaks
        uses: gitleaks/gitleaks-action@v2
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}

  trufflehog:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0

      - name: TruffleHog
        uses: trufflesecurity/trufflehog@main
        with:
          path: ./
          base: ${{ github.event.repository.default_branch }}
          head: HEAD
          extra_args: --only-verified
```

## 시크릿 관리 가이드

```yaml
# 환경 변수 사용
environment:
  development:
    source: ".env.local"
    example: ".env.example"
  production:
    source: "AWS Secrets Manager / HashiCorp Vault"

# 절대 커밋하면 안 되는 파일
gitignore:
  - .env
  - .env.local
  - .env.*.local
  - credentials.json
  - serviceAccountKey.json
  - *.pem
  - *.key
```

## 출력 형식

```
🔐 시크릿 스캔 완료

스캔 범위: 전체 저장소 (최근 100 커밋)
스캔 시간: 12초

탐지된 시크릿:
┌────────────────────┬──────────┬─────────────────────┐
│ 유형               │ 건수     │ 파일                │
├────────────────────┼──────────┼─────────────────────┤
│ AWS Access Key     │ 1        │ config/aws.ts       │
│ GitHub Token       │ 1        │ scripts/deploy.sh   │
│ Database URL       │ 2        │ .env.production     │
└────────────────────┴──────────┴─────────────────────┘

⚠️ 즉시 조치 필요:
1. 노출된 시크릿 즉시 로테이션
2. Git 히스토리에서 제거 (BFG 또는 git filter-branch)
3. 환경 변수 또는 시크릿 매니저로 이동

권장 조치:
1. gitleaks protect --staged 를 pre-commit hook으로 설정
2. AWS Secrets Manager / HashiCorp Vault 사용
3. .gitignore에 민감한 파일 추가
```

## 관련 명령어

- `/security-scan` - 종합 보안 스캔
- `/security-vault` - Vault 설정
- `/security-rotation` - 시크릿 로테이션
