---
name: mcp-filesystem
description: "Filesystem MCP 통합. 파일/디렉토리 작업, 파일 검색, 콘텐츠 읽기/쓰기, 권한 관리. Use for file operations. Keywords: filesystem, file, directory, read, write, search."
---

# Filesystem MCP Integration

파일 시스템을 안전하게 탐색하고 조작합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: file-navigator
    trigger: 파일 탐색 시
    role: 디렉토리 구조 탐색 및 분석

  - name: content-manager
    trigger: 콘텐츠 작업 시
    role: 파일 읽기/쓰기/수정

  - name: search-engine
    trigger: 검색 시
    role: 파일 및 콘텐츠 검색
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "filesystem": {
      "command": "npx",
      "args": ["-y", "@anthropic/filesystem-mcp"],
      "env": {
        "ALLOWED_PATHS": "${PROJECT_ROOT}",
        "READ_ONLY": "false"
      }
    }
  }
}
```

## 파일 시스템 작업

```typescript
// src/filesystem/operations.ts
interface FileInfo {
  path: string;
  name: string;
  type: 'file' | 'directory' | 'symlink';
  size: number;
  modified: Date;
  created: Date;
  permissions: string;
}

interface DirectoryListing {
  path: string;
  entries: FileInfo[];
  totalFiles: number;
  totalDirectories: number;
  totalSize: number;
}

// MCP 도구 매핑
const filesystemTools = {
  // 디렉토리 목록
  listDirectory: (path: string) => ({
    tool: 'fs_list_directory',
    args: { path }
  }),

  // 파일 읽기
  readFile: (path: string) => ({
    tool: 'fs_read_file',
    args: { path }
  }),

  // 파일 쓰기
  writeFile: (path: string, content: string) => ({
    tool: 'fs_write_file',
    args: { path, content }
  }),

  // 파일 생성
  createFile: (path: string, content: string = '') => ({
    tool: 'fs_create_file',
    args: { path, content }
  }),

  // 디렉토리 생성
  createDirectory: (path: string, recursive: boolean = true) => ({
    tool: 'fs_create_directory',
    args: { path, recursive }
  }),

  // 파일/디렉토리 삭제
  delete: (path: string, recursive: boolean = false) => ({
    tool: 'fs_delete',
    args: { path, recursive }
  }),

  // 이동/이름 변경
  move: (source: string, destination: string) => ({
    tool: 'fs_move',
    args: { source, destination }
  }),

  // 복사
  copy: (source: string, destination: string) => ({
    tool: 'fs_copy',
    args: { source, destination }
  }),

  // 파일 정보
  getInfo: (path: string) => ({
    tool: 'fs_get_info',
    args: { path }
  }),

  // 파일 검색
  search: (pattern: string, path: string = '.') => ({
    tool: 'fs_search',
    args: { pattern, path }
  }),

  // 콘텐츠 검색 (grep)
  grep: (pattern: string, path: string = '.', options?: GrepOptions) => ({
    tool: 'fs_grep',
    args: { pattern, path, ...options }
  })
};

interface GrepOptions {
  recursive?: boolean;
  ignoreCase?: boolean;
  includePattern?: string;
  excludePattern?: string;
  maxResults?: number;
}
```

## 프로젝트 구조 분석

```typescript
// src/filesystem/analyzer.ts
interface ProjectStructure {
  root: string;
  type: ProjectType;
  structure: DirectoryNode;
  stats: ProjectStats;
  config: ConfigFile[];
}

type ProjectType =
  | 'nodejs'
  | 'python'
  | 'go'
  | 'rust'
  | 'java'
  | 'unknown';

interface DirectoryNode {
  name: string;
  path: string;
  type: 'file' | 'directory';
  children?: DirectoryNode[];
  size?: number;
  language?: string;
}

interface ProjectStats {
  totalFiles: number;
  totalDirectories: number;
  totalSize: number;
  filesByExtension: Record<string, number>;
  largestFiles: { path: string; size: number }[];
}

interface ConfigFile {
  name: string;
  path: string;
  type: string;
}

// 프로젝트 분석
async function analyzeProject(rootPath: string): Promise<ProjectStructure> {
  // 프로젝트 타입 감지
  const configFiles = await detectConfigFiles(rootPath);
  const projectType = detectProjectType(configFiles);

  // 디렉토리 구조 빌드
  const structure = await buildDirectoryTree(rootPath, {
    maxDepth: 5,
    ignore: ['node_modules', '.git', '__pycache__', 'dist', 'build']
  });

  // 통계 계산
  const stats = calculateStats(structure);

  return {
    root: rootPath,
    type: projectType,
    structure,
    stats,
    config: configFiles
  };
}

async function detectConfigFiles(rootPath: string): Promise<ConfigFile[]> {
  const configPatterns = [
    { name: 'package.json', type: 'nodejs' },
    { name: 'tsconfig.json', type: 'typescript' },
    { name: 'pyproject.toml', type: 'python' },
    { name: 'requirements.txt', type: 'python' },
    { name: 'go.mod', type: 'go' },
    { name: 'Cargo.toml', type: 'rust' },
    { name: 'pom.xml', type: 'java' },
    { name: '.env', type: 'env' },
    { name: 'docker-compose.yml', type: 'docker' },
    { name: 'Dockerfile', type: 'docker' }
  ];

  const found: ConfigFile[] = [];

  for (const config of configPatterns) {
    // MCP fs_get_info 호출하여 파일 존재 확인
    // if (exists) found.push(config);
  }

  return found;
}

function detectProjectType(configs: ConfigFile[]): ProjectType {
  const types = configs.map(c => c.type);

  if (types.includes('nodejs') || types.includes('typescript')) return 'nodejs';
  if (types.includes('python')) return 'python';
  if (types.includes('go')) return 'go';
  if (types.includes('rust')) return 'rust';
  if (types.includes('java')) return 'java';

  return 'unknown';
}
```

## 파일 템플릿

```typescript
// src/filesystem/templates.ts
interface FileTemplate {
  name: string;
  extension: string;
  content: string;
  variables: string[];
}

const templates: Record<string, FileTemplate> = {
  'react-component': {
    name: 'React Component',
    extension: 'tsx',
    content: `import React from 'react';

interface {{ComponentName}}Props {
  // props
}

export function {{ComponentName}}({ }: {{ComponentName}}Props) {
  return (
    <div>
      {{ComponentName}}
    </div>
  );
}
`,
    variables: ['ComponentName']
  },

  'express-route': {
    name: 'Express Route',
    extension: 'ts',
    content: `import { Router } from 'express';

const router = Router();

router.get('/', async (req, res) => {
  res.json({ message: '{{routeName}}' });
});

export { router as {{routeName}}Router };
`,
    variables: ['routeName']
  },

  'test-file': {
    name: 'Test File',
    extension: 'test.ts',
    content: `import { describe, it, expect } from 'vitest';
import { {{moduleName}} } from './{{moduleName}}';

describe('{{moduleName}}', () => {
  it('should work', () => {
    expect(true).toBe(true);
  });
});
`,
    variables: ['moduleName']
  }
};

// 템플릿에서 파일 생성
function generateFromTemplate(
  templateName: string,
  variables: Record<string, string>,
  outputPath: string
): string {
  const template = templates[templateName];
  if (!template) throw new Error(`Template not found: ${templateName}`);

  let content = template.content;
  for (const [key, value] of Object.entries(variables)) {
    content = content.replace(new RegExp(`\\{\\{${key}\\}\\}`, 'g'), value);
  }

  // MCP fs_write_file 호출
  return content;
}
```

## 출력 형식

```
📁 Filesystem 분석 완료

프로젝트 경로: /Users/dev/my-project
프로젝트 타입: Node.js (TypeScript)

구조:
my-project/
├── src/
│   ├── components/     (15 files)
│   ├── hooks/          (8 files)
│   ├── utils/          (12 files)
│   └── pages/          (10 files)
├── tests/              (23 files)
├── public/             (5 files)
└── config files        (8 files)

통계:
├── 총 파일: 156개
├── 총 디렉토리: 24개
├── 총 크기: 2.4MB
└── 확장자별:
    ├── .ts: 89개
    ├── .tsx: 45개
    ├── .json: 12개
    └── .md: 10개

설정 파일:
├── package.json ✅
├── tsconfig.json ✅
├── .eslintrc.js ✅
├── .prettierrc ✅
└── docker-compose.yml ✅

가장 큰 파일:
1. src/data/countries.json (450KB)
2. package-lock.json (380KB)
3. src/utils/validators.ts (25KB)
```

## 관련 명령어

- `/util-search` - 검색
- `/project-scaffold` - 스캐폴딩
- `/code-analyzer` - 코드 분석
