---
name: security-penetration
description: "침투 테스트 및 보안 평가. OWASP ZAP, Burp Suite 자동화. 웹 애플리케이션 취약점 진단. Use for penetration testing, security assessment. Keywords: pentest, penetration, zap, burp, owasp, vulnerability."
---

# Penetration Testing

웹 애플리케이션 보안 취약점을 진단하고 침투 테스트를 수행합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: vulnerability-assessor
    trigger: 취약점 평가 시
    role: OWASP Top 10 기반 취약점 평가

  - name: exploit-tester
    trigger: 익스플로잇 테스트 시
    role: 발견된 취약점 검증

  - name: report-generator
    trigger: 리포트 생성 시
    role: 보안 평가 리포트 작성
```

## OWASP ZAP 자동화

```yaml
# zap/zap-automation.yaml
env:
  contexts:
    - name: "MyApp"
      urls:
        - "https://staging.example.com"
      includePaths:
        - "https://staging.example.com/.*"
      excludePaths:
        - "https://staging.example.com/logout"
      authentication:
        method: "form"
        parameters:
          loginUrl: "https://staging.example.com/login"
          loginRequestData: "username={%username%}&password={%password%}"
        verification:
          method: "response"
          loggedInRegex: "\\QWelcome\\E"
      users:
        - name: "test-user"
          credentials:
            username: "testuser"
            password: "${ZAP_TEST_PASSWORD}"

jobs:
  - type: spider
    parameters:
      context: "MyApp"
      user: "test-user"
      maxDuration: 10
      maxDepth: 5

  - type: spiderAjax
    parameters:
      context: "MyApp"
      user: "test-user"
      maxDuration: 10

  - type: passiveScan-wait
    parameters:
      maxDuration: 5

  - type: activeScan
    parameters:
      context: "MyApp"
      user: "test-user"
      policy: "Default Policy"
      maxRuleDurationInMins: 5
      maxScanDurationInMins: 30

  - type: report
    parameters:
      template: "modern"
      reportDir: "/zap/reports"
      reportFile: "zap-report"
      reportTitle: "Security Assessment Report"
    risks:
      - high
      - medium
      - low
```

## GitHub Actions 통합

```yaml
# .github/workflows/security-pentest.yml
name: Security Penetration Test

on:
  schedule:
    - cron: '0 2 * * 0'  # 매주 일요일 02:00
  workflow_dispatch:

jobs:
  zap-scan:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Start application
        run: |
          docker-compose -f docker-compose.test.yml up -d
          sleep 30

      - name: OWASP ZAP Full Scan
        uses: zaproxy/action-full-scan@v0.7.0
        with:
          target: 'http://localhost:3000'
          rules_file_name: '.zap/rules.tsv'
          cmd_options: '-a -j -l WARN'

      - name: Upload ZAP Report
        uses: actions/upload-artifact@v4
        with:
          name: zap-report
          path: report_html.html

      - name: Create Issue on High Findings
        if: failure()
        uses: actions/github-script@v7
        with:
          script: |
            github.rest.issues.create({
              owner: context.repo.owner,
              repo: context.repo.repo,
              title: '🔴 Security vulnerabilities detected',
              body: 'ZAP scan found security issues. Check the workflow artifacts.',
              labels: ['security', 'high-priority']
            })
```

## Nuclei 템플릿

```yaml
# nuclei/custom-templates/api-security.yaml
id: api-security-check

info:
  name: API Security Check
  author: security-team
  severity: medium
  tags: api,security

requests:
  - method: GET
    path:
      - "{{BaseURL}}/api/v1/users"
    headers:
      Content-Type: application/json
    matchers-condition: or
    matchers:
      - type: status
        status:
          - 200
        condition: and
      - type: word
        words:
          - "password"
          - "secret"
          - "token"
        condition: or
    extractors:
      - type: regex
        regex:
          - '"password"\s*:\s*"[^"]+"'

---
id: cors-misconfiguration

info:
  name: CORS Misconfiguration
  severity: medium

requests:
  - method: GET
    path:
      - "{{BaseURL}}"
    headers:
      Origin: https://evil.com
    matchers:
      - type: word
        part: header
        words:
          - "Access-Control-Allow-Origin: https://evil.com"
          - "Access-Control-Allow-Origin: *"
        condition: or
```

## 보안 체크리스트

```yaml
# OWASP Top 10 2021
owaspChecklist:
  A01_BrokenAccessControl:
    tests:
      - name: "IDOR 테스트"
        method: "다른 사용자 리소스 접근 시도"
      - name: "권한 상승 테스트"
        method: "일반 사용자로 관리자 기능 접근"

  A02_CryptographicFailures:
    tests:
      - name: "SSL/TLS 설정"
        method: "testssl.sh 실행"
      - name: "민감 데이터 전송"
        method: "HTTPS 강제 확인"

  A03_Injection:
    tests:
      - name: "SQL Injection"
        payloads:
          - "' OR '1'='1"
          - "1; DROP TABLE users--"
      - name: "XSS"
        payloads:
          - "<script>alert(1)</script>"
          - "javascript:alert(1)"

  A05_SecurityMisconfiguration:
    tests:
      - name: "기본 자격증명"
        method: "admin/admin, root/root 등 시도"
      - name: "디버그 모드"
        method: "에러 메시지 상세 정보 확인"

  A07_AuthenticationFailures:
    tests:
      - name: "무차별 대입"
        method: "10회 이상 로그인 실패 후 잠금 확인"
      - name: "세션 관리"
        method: "로그아웃 후 세션 무효화 확인"
```

## 출력 형식

```
🔓 침투 테스트 완료

대상: https://staging.example.com
스캔 시간: 45분
테스트 범위: OWASP Top 10

취약점 요약:
┌───────────────────────────┬───────┬───────────┐
│ 취약점                    │ 심각도 │ 상태      │
├───────────────────────────┼───────┼───────────┤
│ SQL Injection (A03)       │ High   │ 확인됨   │
│ XSS Reflected (A03)       │ Medium │ 확인됨   │
│ Missing Rate Limiting     │ Low    │ 확인됨   │
│ CORS Misconfiguration     │ Medium │ 확인됨   │
└───────────────────────────┴───────┴───────────┘

상세 발견사항:
1. [HIGH] SQL Injection
   위치: /api/users?id=
   PoC: /api/users?id=1' OR '1'='1

2. [MEDIUM] Reflected XSS
   위치: /search?q=
   PoC: /search?q=<script>alert(1)</script>

권장 조치:
1. 파라미터화된 쿼리 사용
2. 입력값 검증 및 출력 인코딩
3. Rate limiting 구현
4. CORS 정책 강화
```

## 관련 명령어

- `/security-scan` - 종합 보안 스캔
- `/security-sast` - 정적 분석
- `/security-compliance` - 컴플라이언스 검사
