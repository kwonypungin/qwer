---
name: util-cli
description: "CLI 도구 개발. 명령행 인터페이스 생성, 인자 파싱, 인터랙티브 프롬프트. Use for CLI tool development. Keywords: cli, command-line, terminal, commander, inquirer."
---

# CLI Tool Development

명령행 인터페이스 도구를 개발합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: command-designer
    trigger: 명령어 설계 시
    role: CLI 명령어 구조 설계

  - name: prompt-builder
    trigger: 프롬프트 생성 시
    role: 인터랙티브 프롬프트 구성

  - name: output-formatter
    trigger: 출력 포맷 시
    role: 터미널 출력 포맷팅
```

## Commander.js 기반 CLI

```typescript
// src/cli.ts
import { Command } from 'commander';
import { version } from '../package.json';

const program = new Command();

program
  .name('my-cli')
  .description('My awesome CLI tool')
  .version(version);

// 하위 명령어: init
program
  .command('init')
  .description('Initialize a new project')
  .option('-t, --template <name>', 'Project template', 'default')
  .option('-d, --directory <path>', 'Target directory', '.')
  .option('--skip-install', 'Skip dependency installation')
  .action(async (options) => {
    const { initProject } = await import('./commands/init');
    await initProject(options);
  });

// 하위 명령어: generate
program
  .command('generate <type> <name>')
  .alias('g')
  .description('Generate a new component/module')
  .option('-p, --path <path>', 'Output path')
  .option('--dry-run', 'Show what would be generated')
  .action(async (type, name, options) => {
    const { generate } = await import('./commands/generate');
    await generate(type, name, options);
  });

// 하위 명령어: build
program
  .command('build')
  .description('Build the project')
  .option('-w, --watch', 'Watch for changes')
  .option('-m, --minify', 'Minify output')
  .option('--sourcemap', 'Generate sourcemaps')
  .action(async (options) => {
    const { build } = await import('./commands/build');
    await build(options);
  });

// 하위 명령어: dev
program
  .command('dev')
  .description('Start development server')
  .option('-p, --port <number>', 'Port number', '3000')
  .option('-o, --open', 'Open in browser')
  .action(async (options) => {
    const { dev } = await import('./commands/dev');
    await dev(options);
  });

program.parse();
```

## 인터랙티브 프롬프트

```typescript
// src/commands/init.ts
import inquirer from 'inquirer';
import chalk from 'chalk';
import ora from 'ora';
import { mkdir, writeFile } from 'fs/promises';
import { join } from 'path';

interface InitOptions {
  template: string;
  directory: string;
  skipInstall: boolean;
}

export async function initProject(options: InitOptions) {
  console.log(chalk.blue.bold('\n🚀 Project Initialization\n'));

  // 인터랙티브 질문
  const answers = await inquirer.prompt([
    {
      type: 'input',
      name: 'name',
      message: 'Project name:',
      default: 'my-project',
      validate: (input) => /^[a-z0-9-]+$/.test(input) || 'Use lowercase letters, numbers, and hyphens only',
    },
    {
      type: 'list',
      name: 'template',
      message: 'Select a template:',
      choices: [
        { name: 'Default (TypeScript)', value: 'default' },
        { name: 'React App', value: 'react' },
        { name: 'API Server', value: 'api' },
        { name: 'CLI Tool', value: 'cli' },
      ],
      default: options.template,
    },
    {
      type: 'checkbox',
      name: 'features',
      message: 'Select features:',
      choices: [
        { name: 'ESLint', value: 'eslint', checked: true },
        { name: 'Prettier', value: 'prettier', checked: true },
        { name: 'Testing (Vitest)', value: 'vitest', checked: true },
        { name: 'Docker', value: 'docker' },
        { name: 'GitHub Actions', value: 'ci' },
      ],
    },
    {
      type: 'confirm',
      name: 'install',
      message: 'Install dependencies?',
      default: !options.skipInstall,
    },
  ]);

  const projectDir = join(options.directory, answers.name);

  // 스피너로 진행 상태 표시
  const spinner = ora('Creating project structure...').start();

  try {
    await mkdir(projectDir, { recursive: true });
    await mkdir(join(projectDir, 'src'), { recursive: true });

    // package.json 생성
    await writeFile(
      join(projectDir, 'package.json'),
      JSON.stringify({
        name: answers.name,
        version: '0.1.0',
        type: 'module',
        scripts: {
          dev: 'tsx watch src/index.ts',
          build: 'tsup src/index.ts',
          test: 'vitest',
        },
      }, null, 2)
    );

    spinner.succeed('Project structure created');

    // 의존성 설치
    if (answers.install) {
      spinner.start('Installing dependencies...');
      const { execSync } = await import('child_process');
      execSync('npm install', { cwd: projectDir, stdio: 'pipe' });
      spinner.succeed('Dependencies installed');
    }

    // 완료 메시지
    console.log('\n' + chalk.green.bold('✅ Project created successfully!') + '\n');
    console.log('Next steps:');
    console.log(chalk.cyan(`  cd ${answers.name}`));
    console.log(chalk.cyan('  npm run dev'));
    console.log('');

  } catch (error) {
    spinner.fail('Failed to create project');
    console.error(chalk.red(error.message));
    process.exit(1);
  }
}
```

## 출력 포맷팅

```typescript
// src/utils/output.ts
import chalk from 'chalk';
import Table from 'cli-table3';

// 성공 메시지
export function success(message: string) {
  console.log(chalk.green('✅ ') + message);
}

// 오류 메시지
export function error(message: string) {
  console.error(chalk.red('❌ ') + message);
}

// 경고 메시지
export function warn(message: string) {
  console.warn(chalk.yellow('⚠️ ') + message);
}

// 정보 메시지
export function info(message: string) {
  console.log(chalk.blue('ℹ️ ') + message);
}

// 테이블 출력
export function table(headers: string[], rows: string[][]) {
  const t = new Table({
    head: headers.map(h => chalk.cyan.bold(h)),
    style: { head: [], border: [] },
  });
  rows.forEach(row => t.push(row));
  console.log(t.toString());
}

// 진행률 바
export function progress(current: number, total: number, label = '') {
  const width = 30;
  const percent = Math.round((current / total) * 100);
  const filled = Math.round((current / total) * width);
  const empty = width - filled;

  const bar = chalk.green('█'.repeat(filled)) + chalk.gray('░'.repeat(empty));
  process.stdout.write(`\r${bar} ${percent}% ${label}`);

  if (current === total) {
    console.log('');
  }
}

// JSON 예쁘게 출력
export function json(data: unknown) {
  console.log(JSON.stringify(data, null, 2));
}

// 박스 출력
export function box(title: string, content: string) {
  const lines = content.split('\n');
  const width = Math.max(title.length, ...lines.map(l => l.length)) + 4;
  const border = '─'.repeat(width);

  console.log(`┌${border}┐`);
  console.log(`│ ${chalk.bold(title.padEnd(width - 2))} │`);
  console.log(`├${border}┤`);
  lines.forEach(line => {
    console.log(`│ ${line.padEnd(width - 2)} │`);
  });
  console.log(`└${border}┘`);
}
```

## package.json 설정

```json
{
  "name": "my-cli",
  "version": "1.0.0",
  "type": "module",
  "bin": {
    "my-cli": "./dist/cli.js"
  },
  "scripts": {
    "dev": "tsx watch src/cli.ts",
    "build": "tsup src/cli.ts --format esm --dts",
    "link": "npm link"
  },
  "dependencies": {
    "commander": "^11.0.0",
    "inquirer": "^9.0.0",
    "chalk": "^5.0.0",
    "ora": "^7.0.0",
    "cli-table3": "^0.6.0"
  }
}
```

## 출력 형식

```
🔧 CLI 도구 생성 완료

이름: my-cli
버전: 1.0.0

명령어 구조:
my-cli
├── init         - 프로젝트 초기화
├── generate (g) - 코드 생성
├── build        - 빌드
└── dev          - 개발 서버

기능:
✅ Commander.js 기반 명령어 파싱
✅ Inquirer.js 인터랙티브 프롬프트
✅ Chalk 컬러 출력
✅ Ora 스피너
✅ 테이블 출력

설치:
npm link          # 로컬 설치
npm publish       # npm 배포

사용:
my-cli init
my-cli generate component Button
my-cli build --watch
```

## 관련 명령어

- `/project-init` - 프로젝트 초기화
- `/project-scaffold` - 스캐폴딩
- `/doc-readme` - README 생성
