---
name: util-npm
description: "NPM 패키지 관리. 의존성 분석, 버전 관리, 패키지 배포, 보안 검사. Use for npm package management. Keywords: npm, package, dependency, publish, audit."
---

# NPM Package Management

NPM 패키지를 효율적으로 관리합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: dependency-analyzer
    trigger: 의존성 분석 시
    role: 패키지 의존성 트리 분석

  - name: version-manager
    trigger: 버전 관리 시
    role: SemVer 기반 버전 업데이트

  - name: package-publisher
    trigger: 배포 시
    role: npm 레지스트리 배포 자동화
```

## 의존성 분석

```typescript
// scripts/analyze-deps.ts
import { execSync } from 'child_process';

interface DependencyInfo {
  name: string;
  version: string;
  latest: string;
  type: 'dependencies' | 'devDependencies' | 'peerDependencies';
  outdated: boolean;
  vulnerable: boolean;
}

export async function analyzeDependencies(): Promise<DependencyInfo[]> {
  // 설치된 패키지 정보
  const installed = JSON.parse(
    execSync('npm ls --json --depth=0', { encoding: 'utf-8' })
  );

  // 최신 버전 정보
  const outdated = JSON.parse(
    execSync('npm outdated --json || true', { encoding: 'utf-8' })
  );

  // 보안 취약점
  const audit = JSON.parse(
    execSync('npm audit --json || true', { encoding: 'utf-8' })
  );

  const deps: DependencyInfo[] = [];

  for (const [name, info] of Object.entries(installed.dependencies || {})) {
    const outdatedInfo = outdated[name];
    const vulns = audit.vulnerabilities?.[name];

    deps.push({
      name,
      version: (info as any).version,
      latest: outdatedInfo?.latest || (info as any).version,
      type: 'dependencies',
      outdated: !!outdatedInfo,
      vulnerable: !!vulns,
    });
  }

  return deps;
}

// 미사용 의존성 찾기
export function findUnusedDeps(): string[] {
  try {
    const result = execSync('npx depcheck --json', { encoding: 'utf-8' });
    const parsed = JSON.parse(result);
    return [...(parsed.dependencies || []), ...(parsed.devDependencies || [])];
  } catch {
    return [];
  }
}
```

## 패키지 배포 자동화

```typescript
// scripts/publish-package.ts
import { execSync } from 'child_process';
import { readFileSync, writeFileSync } from 'fs';
import semver from 'semver';

interface PublishOptions {
  bump: 'patch' | 'minor' | 'major' | 'prerelease';
  tag?: string;
  dryRun?: boolean;
  otp?: string;
}

export async function publishPackage(options: PublishOptions) {
  const pkg = JSON.parse(readFileSync('package.json', 'utf-8'));
  const currentVersion = pkg.version;

  // 버전 업데이트
  const newVersion = semver.inc(currentVersion, options.bump);
  if (!newVersion) {
    throw new Error(`Invalid version bump: ${options.bump}`);
  }

  console.log(`📦 Publishing ${pkg.name}`);
  console.log(`   Version: ${currentVersion} → ${newVersion}`);

  if (options.dryRun) {
    console.log('   [DRY RUN] Would publish to npm');
    return;
  }

  // package.json 업데이트
  pkg.version = newVersion;
  writeFileSync('package.json', JSON.stringify(pkg, null, 2) + '\n');

  // 빌드
  console.log('   Building...');
  execSync('npm run build', { stdio: 'inherit' });

  // 테스트
  console.log('   Testing...');
  execSync('npm test', { stdio: 'inherit' });

  // 배포
  const tag = options.tag || 'latest';
  const otpArg = options.otp ? `--otp=${options.otp}` : '';

  console.log(`   Publishing with tag: ${tag}`);
  execSync(`npm publish --tag ${tag} ${otpArg}`, { stdio: 'inherit' });

  // Git 태그
  execSync(`git add package.json`);
  execSync(`git commit -m "chore: release v${newVersion}"`);
  execSync(`git tag -a v${newVersion} -m "Release v${newVersion}"`);
  execSync(`git push && git push --tags`);

  console.log(`✅ Published ${pkg.name}@${newVersion}`);
}
```

## package.json 최적화

```typescript
// scripts/optimize-package.ts
import { readFileSync, writeFileSync } from 'fs';

interface PackageJson {
  name: string;
  version: string;
  description?: string;
  main?: string;
  module?: string;
  types?: string;
  exports?: Record<string, any>;
  files?: string[];
  scripts?: Record<string, string>;
  dependencies?: Record<string, string>;
  devDependencies?: Record<string, string>;
  peerDependencies?: Record<string, string>;
  engines?: Record<string, string>;
  publishConfig?: Record<string, any>;
  [key: string]: any;
}

export function optimizePackageJson(): void {
  const pkg: PackageJson = JSON.parse(readFileSync('package.json', 'utf-8'));

  // exports 필드 추가 (모던 패키지)
  if (!pkg.exports && pkg.main) {
    pkg.exports = {
      '.': {
        import: pkg.module || './dist/index.mjs',
        require: pkg.main,
        types: pkg.types || './dist/index.d.ts',
      },
    };
  }

  // files 필드 최적화
  pkg.files = pkg.files || ['dist', 'README.md', 'LICENSE'];

  // engines 추가
  pkg.engines = pkg.engines || {
    node: '>=18.0.0',
  };

  // publishConfig
  pkg.publishConfig = pkg.publishConfig || {
    access: 'public',
    registry: 'https://registry.npmjs.org/',
  };

  // 정렬된 의존성
  if (pkg.dependencies) {
    pkg.dependencies = sortObject(pkg.dependencies);
  }
  if (pkg.devDependencies) {
    pkg.devDependencies = sortObject(pkg.devDependencies);
  }

  writeFileSync('package.json', JSON.stringify(pkg, null, 2) + '\n');
  console.log('✅ package.json optimized');
}

function sortObject(obj: Record<string, string>): Record<string, string> {
  return Object.fromEntries(Object.entries(obj).sort(([a], [b]) => a.localeCompare(b)));
}
```

## npm 스크립트 템플릿

```json
{
  "scripts": {
    "dev": "tsup src/index.ts --watch",
    "build": "tsup src/index.ts --format cjs,esm --dts --clean",
    "test": "vitest run",
    "test:watch": "vitest",
    "test:coverage": "vitest run --coverage",
    "lint": "eslint src --ext .ts,.tsx",
    "lint:fix": "eslint src --ext .ts,.tsx --fix",
    "format": "prettier --write \"src/**/*.{ts,tsx}\"",
    "typecheck": "tsc --noEmit",
    "prepublishOnly": "npm run build && npm test",
    "version": "npm run build",
    "postversion": "git push && git push --tags",
    "release": "npm version patch && npm publish",
    "release:minor": "npm version minor && npm publish",
    "release:major": "npm version major && npm publish",
    "deps:check": "npx depcheck",
    "deps:update": "npx npm-check-updates -u && npm install",
    "audit": "npm audit",
    "audit:fix": "npm audit fix"
  }
}
```

## 출력 형식

```
📦 NPM 패키지 분석 완료

패키지: my-package@1.2.3

의존성 현황:
├── dependencies: 12개
├── devDependencies: 8개
└── peerDependencies: 2개

업데이트 필요:
⚠️ lodash: 4.17.20 → 4.17.21
⚠️ axios: 0.21.0 → 1.6.0 (major)

보안 취약점:
🔴 High: 1개
🟡 Moderate: 2개

미사용 의존성:
- moment (제거 권장)
- underscore (제거 권장)

권장 조치:
1. npm audit fix로 보안 패치
2. npm update lodash로 minor 업데이트
3. npx depcheck으로 미사용 패키지 정리
```

## 관련 명령어

- `/project-init` - 프로젝트 초기화
- `/project-release` - 릴리즈 관리
- `/security-dependency` - 의존성 보안 검사
