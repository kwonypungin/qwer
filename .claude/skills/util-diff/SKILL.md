---
name: util-diff
description: "코드 비교 및 패치. 파일 diff, 디렉토리 비교, 패치 생성/적용, 머지 도구. Use for code comparison. Keywords: diff, patch, compare, merge, conflict."
---

# Code Diff & Patch

코드 비교와 패치 관리 도구를 제공합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: diff-analyzer
    trigger: diff 분석 시
    role: 변경사항 분석 및 요약

  - name: patch-generator
    trigger: 패치 생성 시
    role: 적용 가능한 패치 파일 생성

  - name: merge-resolver
    trigger: 충돌 해결 시
    role: 머지 충돌 분석 및 해결 제안
```

## Diff 유틸리티

```typescript
// src/utils/diff.ts
import * as Diff from 'diff';

interface DiffResult {
  added: number;
  removed: number;
  changed: number;
  hunks: DiffHunk[];
}

interface DiffHunk {
  oldStart: number;
  oldLines: number;
  newStart: number;
  newLines: number;
  lines: DiffLine[];
}

interface DiffLine {
  type: 'add' | 'remove' | 'context';
  content: string;
  lineNumber: { old?: number; new?: number };
}

export function compareFiles(oldContent: string, newContent: string): DiffResult {
  const changes = Diff.structuredPatch('old', 'new', oldContent, newContent, '', '', {
    context: 3,
  });

  let added = 0;
  let removed = 0;
  let changed = 0;

  const hunks: DiffHunk[] = changes.hunks.map((hunk) => {
    const lines: DiffLine[] = [];
    let oldLine = hunk.oldStart;
    let newLine = hunk.newStart;

    for (const line of hunk.lines) {
      if (line.startsWith('+')) {
        added++;
        lines.push({
          type: 'add',
          content: line.substring(1),
          lineNumber: { new: newLine++ },
        });
      } else if (line.startsWith('-')) {
        removed++;
        lines.push({
          type: 'remove',
          content: line.substring(1),
          lineNumber: { old: oldLine++ },
        });
      } else {
        lines.push({
          type: 'context',
          content: line.substring(1),
          lineNumber: { old: oldLine++, new: newLine++ },
        });
      }
    }

    return {
      oldStart: hunk.oldStart,
      oldLines: hunk.oldLines,
      newStart: hunk.newStart,
      newLines: hunk.newLines,
      lines,
    };
  });

  // 변경된 줄 계산 (add와 remove가 같이 있는 경우)
  changed = Math.min(added, removed);
  added -= changed;
  removed -= changed;

  return { added, removed, changed, hunks };
}

// 세 파일 비교 (머지 충돌 감지)
export function threeWayMerge(
  base: string,
  ours: string,
  theirs: string
): { merged: string; conflicts: Conflict[] } {
  const result = Diff.merge(base, ours, theirs);

  const conflicts: Conflict[] = [];

  // 충돌 감지
  const lines = result.split('\n');
  let inConflict = false;
  let conflictStart = 0;

  for (let i = 0; i < lines.length; i++) {
    if (lines[i].startsWith('<<<<<<<')) {
      inConflict = true;
      conflictStart = i;
    } else if (lines[i].startsWith('>>>>>>>') && inConflict) {
      conflicts.push({
        startLine: conflictStart,
        endLine: i,
        oursContent: extractSection(lines, conflictStart, '======='),
        theirsContent: extractSection(lines, lines.indexOf('=======', conflictStart), '>>>>>>>'),
      });
      inConflict = false;
    }
  }

  return { merged: result, conflicts };
}

interface Conflict {
  startLine: number;
  endLine: number;
  oursContent: string;
  theirsContent: string;
}

function extractSection(lines: string[], start: number, endMarker: string): string {
  const result: string[] = [];
  for (let i = start + 1; i < lines.length && !lines[i].startsWith(endMarker); i++) {
    result.push(lines[i]);
  }
  return result.join('\n');
}
```

## 패치 생성/적용

```typescript
// src/utils/patch.ts
import * as Diff from 'diff';
import * as fs from 'fs';
import * as path from 'path';

export function createPatch(
  oldFile: string,
  newFile: string,
  oldContent: string,
  newContent: string
): string {
  return Diff.createTwoFilesPatch(oldFile, newFile, oldContent, newContent, '', '', {
    context: 3,
  });
}

export function createMultiFilePatch(
  changes: Array<{
    oldPath: string;
    newPath: string;
    oldContent: string;
    newContent: string;
  }>
): string {
  return changes
    .map((c) => createPatch(c.oldPath, c.newPath, c.oldContent, c.newContent))
    .join('\n');
}

export function applyPatch(
  content: string,
  patch: string,
  options: { fuzz?: number } = {}
): { success: boolean; result: string; rejected?: string[] } {
  const result = Diff.applyPatch(content, patch, {
    fuzzFactor: options.fuzz ?? 0,
  });

  if (result === false) {
    return { success: false, result: content, rejected: ['Patch failed to apply'] };
  }

  return { success: true, result };
}

// 디렉토리 diff
export function diffDirectories(
  dir1: string,
  dir2: string,
  options: { extensions?: string[] } = {}
): Array<{
  file: string;
  status: 'added' | 'removed' | 'modified' | 'unchanged';
  diff?: string;
}> {
  const { extensions = ['.ts', '.tsx', '.js', '.jsx'] } = options;

  const files1 = getFilesRecursive(dir1).filter((f) =>
    extensions.some((ext) => f.endsWith(ext))
  );
  const files2 = getFilesRecursive(dir2).filter((f) =>
    extensions.some((ext) => f.endsWith(ext))
  );

  const results: Array<{
    file: string;
    status: 'added' | 'removed' | 'modified' | 'unchanged';
    diff?: string;
  }> = [];

  const allFiles = new Set([...files1, ...files2]);

  for (const file of allFiles) {
    const path1 = path.join(dir1, file);
    const path2 = path.join(dir2, file);
    const exists1 = files1.includes(file);
    const exists2 = files2.includes(file);

    if (exists1 && !exists2) {
      results.push({ file, status: 'removed' });
    } else if (!exists1 && exists2) {
      results.push({ file, status: 'added' });
    } else {
      const content1 = fs.readFileSync(path1, 'utf-8');
      const content2 = fs.readFileSync(path2, 'utf-8');

      if (content1 === content2) {
        results.push({ file, status: 'unchanged' });
      } else {
        const diff = createPatch(path1, path2, content1, content2);
        results.push({ file, status: 'modified', diff });
      }
    }
  }

  return results;
}

function getFilesRecursive(dir: string, base = ''): string[] {
  const entries = fs.readdirSync(dir, { withFileTypes: true });
  const files: string[] = [];

  for (const entry of entries) {
    const fullPath = path.join(dir, entry.name);
    const relativePath = path.join(base, entry.name);

    if (entry.isDirectory() && !entry.name.startsWith('.') && entry.name !== 'node_modules') {
      files.push(...getFilesRecursive(fullPath, relativePath));
    } else if (entry.isFile()) {
      files.push(relativePath);
    }
  }

  return files;
}
```

## 시각적 Diff 출력

```typescript
// src/utils/diff-display.ts
import chalk from 'chalk';

interface DisplayOptions {
  context?: number;
  lineNumbers?: boolean;
  colorize?: boolean;
}

export function displayDiff(
  oldContent: string,
  newContent: string,
  options: DisplayOptions = {}
): void {
  const { context = 3, lineNumbers = true, colorize = true } = options;

  const diff = Diff.structuredPatch('old', 'new', oldContent, newContent, '', '', {
    context,
  });

  for (const hunk of diff.hunks) {
    // Hunk 헤더
    console.log(
      chalk.cyan(`@@ -${hunk.oldStart},${hunk.oldLines} +${hunk.newStart},${hunk.newLines} @@`)
    );

    let oldLine = hunk.oldStart;
    let newLine = hunk.newStart;

    for (const line of hunk.lines) {
      let prefix = '';
      let content = line.substring(1);
      let colorFn = (s: string) => s;

      if (line.startsWith('+')) {
        prefix = lineNumbers ? `    ${String(newLine++).padStart(4)} ` : '';
        colorFn = colorize ? chalk.green : (s: string) => s;
        console.log(colorFn(`${prefix}+ ${content}`));
      } else if (line.startsWith('-')) {
        prefix = lineNumbers ? `${String(oldLine++).padStart(4)}     ` : '';
        colorFn = colorize ? chalk.red : (s: string) => s;
        console.log(colorFn(`${prefix}- ${content}`));
      } else {
        prefix = lineNumbers ? `${String(oldLine++).padStart(4)} ${String(newLine++).padStart(4)} ` : '';
        console.log(chalk.gray(`${prefix}  ${content}`));
      }
    }
  }
}

// 인라인 diff (단어 단위)
export function displayInlineDiff(oldContent: string, newContent: string): void {
  const diff = Diff.diffWords(oldContent, newContent);

  let result = '';
  for (const part of diff) {
    if (part.added) {
      result += chalk.bgGreen.black(part.value);
    } else if (part.removed) {
      result += chalk.bgRed.black(part.value);
    } else {
      result += part.value;
    }
  }

  console.log(result);
}
```

## 출력 형식

```
📊 Diff 분석 완료

비교: src/utils/auth.ts

변경 요약:
├── 추가: 15줄
├── 삭제: 8줄
└── 변경: 5줄

Hunks (3개):
@@ -10,7 +10,12 @@
 import { User } from './types';
-const SECRET = 'hardcoded';
+const SECRET = process.env.JWT_SECRET;

@@ -25,4 +30,8 @@
 export function validateToken(token: string) {
+  if (!token) {
+    throw new AuthError('Token required');
+  }
   return jwt.verify(token, SECRET);
 }

패치 파일 생성:
patches/0001-auth-security-fix.patch

적용 방법:
git apply patches/0001-auth-security-fix.patch
```

## 관련 명령어

- `/util-git` - Git 워크플로우
- `/util-refactor` - 리팩토링 자동화
- `/util-search` - 코드베이스 검색
