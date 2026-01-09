---
name: project-health
description: "프로젝트 건강 상태 분석. 의존성 업데이트, 기술 부채, 코드 품질 메트릭. Use for project health analysis. Keywords: health, dependencies, tech-debt, quality, maintenance."
---

# Project Health Analysis

프로젝트의 전반적인 건강 상태를 분석하고 개선점을 제안합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: dependency-auditor
    trigger: 의존성 분석 시
    role: 의존성 업데이트 및 취약점 분석

  - name: debt-calculator
    trigger: 기술 부채 분석 시
    role: 기술 부채 측정 및 우선순위화

  - name: quality-reporter
    trigger: 품질 리포트 시
    role: 코드 품질 메트릭 수집 및 리포트
```

## 건강 검사 항목

```yaml
healthChecks:
  dependencies:
    outdated:
      critical: "Major version behind"
      warning: "Minor version behind"
    security:
      critical: "High/Critical CVE"
      warning: "Medium CVE"
    maintenance:
      abandoned: "No updates in 2+ years"
      deprecated: "Marked as deprecated"

  codeQuality:
    coverage:
      healthy: ">= 80%"
      warning: ">= 60%"
      critical: "< 60%"
    complexity:
      healthy: "Average < 10"
      warning: "Average < 20"
      critical: "Average >= 20"
    duplication:
      healthy: "< 3%"
      warning: "< 5%"
      critical: ">= 5%"

  documentation:
    readme: "Exists and up-to-date"
    api: "All public APIs documented"
    changelog: "Maintained"

  testing:
    unit: "Present"
    integration: "Present"
    e2e: "Present (for apps)"
```

## 건강 검사 스크립트

```typescript
// scripts/health-check.ts
import { execSync } from 'child_process';

interface HealthReport {
  score: number;
  status: 'healthy' | 'warning' | 'critical';
  checks: HealthCheck[];
  recommendations: string[];
}

interface HealthCheck {
  name: string;
  status: 'pass' | 'warn' | 'fail';
  message: string;
  details?: unknown;
}

async function runHealthCheck(): Promise<HealthReport> {
  const checks: HealthCheck[] = [];
  const recommendations: string[] = [];

  // 1. Dependency check
  const outdated = JSON.parse(
    execSync('npm outdated --json', { encoding: 'utf-8' }).toString() || '{}'
  );

  const outdatedCount = Object.keys(outdated).length;
  checks.push({
    name: 'Dependencies',
    status: outdatedCount === 0 ? 'pass' : outdatedCount < 10 ? 'warn' : 'fail',
    message: `${outdatedCount} packages outdated`,
    details: outdated,
  });

  if (outdatedCount > 0) {
    recommendations.push('Run `npm update` to update minor versions');
    recommendations.push('Review and update major version changes');
  }

  // 2. Security audit
  try {
    execSync('npm audit --audit-level=high', { encoding: 'utf-8' });
    checks.push({
      name: 'Security',
      status: 'pass',
      message: 'No high severity vulnerabilities',
    });
  } catch (error) {
    checks.push({
      name: 'Security',
      status: 'fail',
      message: 'High severity vulnerabilities found',
    });
    recommendations.push('Run `npm audit fix` to fix vulnerabilities');
  }

  // 3. Test coverage
  try {
    const coverage = JSON.parse(
      execSync('npx vitest --coverage --reporter=json', { encoding: 'utf-8' })
    );
    const lineCoverage = coverage.total.lines.pct;

    checks.push({
      name: 'Test Coverage',
      status: lineCoverage >= 80 ? 'pass' : lineCoverage >= 60 ? 'warn' : 'fail',
      message: `${lineCoverage}% line coverage`,
    });

    if (lineCoverage < 80) {
      recommendations.push('Add tests to increase coverage');
    }
  } catch {
    checks.push({
      name: 'Test Coverage',
      status: 'warn',
      message: 'Could not measure coverage',
    });
  }

  // 4. TypeScript strictness
  try {
    execSync('npx tsc --noEmit', { encoding: 'utf-8' });
    checks.push({
      name: 'TypeScript',
      status: 'pass',
      message: 'No type errors',
    });
  } catch {
    checks.push({
      name: 'TypeScript',
      status: 'fail',
      message: 'Type errors found',
    });
    recommendations.push('Fix TypeScript errors');
  }

  // 5. Lint
  try {
    execSync('npx eslint . --max-warnings=0', { encoding: 'utf-8' });
    checks.push({
      name: 'Linting',
      status: 'pass',
      message: 'No lint errors or warnings',
    });
  } catch {
    checks.push({
      name: 'Linting',
      status: 'warn',
      message: 'Lint issues found',
    });
    recommendations.push('Run `npm run lint:fix` to fix lint issues');
  }

  // Calculate overall score
  const passCount = checks.filter((c) => c.status === 'pass').length;
  const score = Math.round((passCount / checks.length) * 100);

  return {
    score,
    status: score >= 80 ? 'healthy' : score >= 60 ? 'warning' : 'critical',
    checks,
    recommendations,
  };
}

// Run and output
runHealthCheck().then((report) => {
  console.log(JSON.stringify(report, null, 2));
});
```

## GitHub Actions 스케줄 검사

```yaml
# .github/workflows/health-check.yml
name: Project Health Check

on:
  schedule:
    - cron: '0 9 * * 1'  # Every Monday at 9 AM
  workflow_dispatch:

jobs:
  health-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-node@v4
        with:
          node-version: 20
          cache: 'npm'

      - run: npm ci

      - name: Run health check
        id: health
        run: |
          npm run health-check > health-report.json
          echo "score=$(jq .score health-report.json)" >> $GITHUB_OUTPUT

      - name: Create issue if unhealthy
        if: steps.health.outputs.score < 60
        uses: actions/github-script@v7
        with:
          script: |
            const report = require('./health-report.json');
            github.rest.issues.create({
              owner: context.repo.owner,
              repo: context.repo.repo,
              title: `⚠️ Project Health Alert: Score ${report.score}`,
              body: `## Health Check Failed\n\nScore: ${report.score}/100\n\n### Checks\n${
                report.checks.map(c => `- ${c.status === 'pass' ? '✅' : '❌'} ${c.name}: ${c.message}`).join('\n')
              }\n\n### Recommendations\n${
                report.recommendations.map(r => `- ${r}`).join('\n')
              }`,
              labels: ['maintenance', 'health']
            });
```

## 출력 형식

```
🏥 프로젝트 건강 상태

전체 점수: 75/100 ⚠️ Warning

검사 결과:
┌─────────────────┬────────┬────────────────────────┐
│ 항목            │ 상태   │ 메시지                 │
├─────────────────┼────────┼────────────────────────┤
│ Dependencies    │ ⚠️     │ 12 packages outdated   │
│ Security        │ ✅     │ No vulnerabilities     │
│ Test Coverage   │ ⚠️     │ 72% line coverage      │
│ TypeScript      │ ✅     │ No type errors         │
│ Linting         │ ✅     │ No lint issues         │
│ Documentation   │ ⚠️     │ README needs update    │
└─────────────────┴────────┴────────────────────────┘

개선 권장사항:
1. 12개 패키지 업데이트 필요
   - axios: 0.21.1 → 1.6.0 (Major)
   - lodash: 4.17.20 → 4.17.21 (Patch)

2. 테스트 커버리지 향상 (현재 72% → 목표 80%)
   - src/services/auth.ts 커버리지 낮음

3. README.md 업데이트 필요
   - 설치 가이드 구버전 참조
```

## 관련 명령어

- `/security-dependency` - 의존성 보안
- `/code-metrics` - 코드 메트릭
- `/code-coverage` - 커버리지 분석
