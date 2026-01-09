---
name: util-search
description: "코드베이스 검색 도구. 파일 검색, 심볼 검색, 참조 추적, 정규식 검색. Use for codebase search. Keywords: search, grep, find, symbol, reference."
---

# Codebase Search

효율적인 코드베이스 검색 도구를 제공합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: pattern-searcher
    trigger: 패턴 검색 시
    role: 정규식 및 glob 패턴 검색

  - name: symbol-finder
    trigger: 심볼 검색 시
    role: 함수, 클래스, 변수 정의 검색

  - name: reference-tracker
    trigger: 참조 추적 시
    role: 심볼 사용처 및 호출 관계 분석
```

## 검색 유틸리티

```typescript
// src/utils/search.ts
import { execSync } from 'child_process';
import { globSync } from 'glob';
import * as fs from 'fs';
import * as path from 'path';

interface SearchResult {
  file: string;
  line: number;
  column?: number;
  content: string;
  match: string;
}

interface SearchOptions {
  pattern: string;
  path?: string;
  include?: string[];
  exclude?: string[];
  caseSensitive?: boolean;
  wholeWord?: boolean;
  maxResults?: number;
}

export function search(options: SearchOptions): SearchResult[] {
  const {
    pattern,
    path: searchPath = '.',
    include = ['**/*.{ts,tsx,js,jsx}'],
    exclude = ['**/node_modules/**', '**/dist/**', '**/.git/**'],
    caseSensitive = false,
    wholeWord = false,
    maxResults = 100,
  } = options;

  const results: SearchResult[] = [];
  const regex = new RegExp(
    wholeWord ? `\\b${pattern}\\b` : pattern,
    caseSensitive ? 'g' : 'gi'
  );

  // 파일 목록 수집
  const files = include.flatMap((glob) =>
    globSync(glob, {
      cwd: searchPath,
      ignore: exclude,
    }).map((f) => path.join(searchPath, f))
  );

  for (const file of files) {
    if (results.length >= maxResults) break;

    try {
      const content = fs.readFileSync(file, 'utf-8');
      const lines = content.split('\n');

      lines.forEach((line, index) => {
        const matches = line.match(regex);
        if (matches) {
          results.push({
            file,
            line: index + 1,
            content: line.trim(),
            match: matches[0],
          });
        }
      });
    } catch {
      // Skip unreadable files
    }
  }

  return results;
}

// ripgrep 기반 고속 검색
export function ripgrepSearch(pattern: string, options: {
  path?: string;
  type?: string;
  context?: number;
} = {}): string {
  const { path: searchPath = '.', type, context = 0 } = options;

  let cmd = `rg --json "${pattern}" ${searchPath}`;

  if (type) cmd += ` -t ${type}`;
  if (context > 0) cmd += ` -C ${context}`;

  try {
    return execSync(cmd, { encoding: 'utf-8' });
  } catch (error: any) {
    return error.stdout || '';
  }
}
```

## 심볼 검색

```typescript
// src/utils/symbol-search.ts
import * as ts from 'typescript';
import * as path from 'path';

interface SymbolInfo {
  name: string;
  kind: string;
  file: string;
  line: number;
  column: number;
  exported: boolean;
}

export function findSymbols(
  projectPath: string,
  symbolName?: string
): SymbolInfo[] {
  const configPath = ts.findConfigFile(projectPath, ts.sys.fileExists);
  if (!configPath) return [];

  const { config } = ts.readConfigFile(configPath, ts.sys.readFile);
  const { fileNames, options } = ts.parseJsonConfigFileContent(
    config,
    ts.sys,
    path.dirname(configPath)
  );

  const program = ts.createProgram(fileNames, options);
  const checker = program.getTypeChecker();
  const symbols: SymbolInfo[] = [];

  for (const sourceFile of program.getSourceFiles()) {
    if (sourceFile.isDeclarationFile) continue;

    ts.forEachChild(sourceFile, function visit(node) {
      // 함수 선언
      if (ts.isFunctionDeclaration(node) && node.name) {
        addSymbol(node.name, 'function', sourceFile, node);
      }
      // 클래스 선언
      if (ts.isClassDeclaration(node) && node.name) {
        addSymbol(node.name, 'class', sourceFile, node);
      }
      // 변수 선언
      if (ts.isVariableStatement(node)) {
        node.declarationList.declarations.forEach((decl) => {
          if (ts.isIdentifier(decl.name)) {
            addSymbol(decl.name, 'variable', sourceFile, node);
          }
        });
      }
      // 인터페이스
      if (ts.isInterfaceDeclaration(node)) {
        addSymbol(node.name, 'interface', sourceFile, node);
      }
      // 타입 별칭
      if (ts.isTypeAliasDeclaration(node)) {
        addSymbol(node.name, 'type', sourceFile, node);
      }

      ts.forEachChild(node, visit);
    });

    function addSymbol(
      nameNode: ts.Identifier,
      kind: string,
      source: ts.SourceFile,
      node: ts.Node
    ) {
      const name = nameNode.text;
      if (symbolName && !name.includes(symbolName)) return;

      const { line, character } = source.getLineAndCharacterOfPosition(
        nameNode.getStart()
      );

      const isExported = !!(
        ts.getCombinedModifierFlags(node as ts.Declaration) &
        ts.ModifierFlags.Export
      );

      symbols.push({
        name,
        kind,
        file: source.fileName,
        line: line + 1,
        column: character + 1,
        exported: isExported,
      });
    }
  }

  return symbols;
}
```

## 참조 검색

```typescript
// src/utils/reference-search.ts
import * as ts from 'typescript';

interface Reference {
  file: string;
  line: number;
  column: number;
  context: string;
  kind: 'definition' | 'reference' | 'import';
}

export function findReferences(
  projectPath: string,
  symbolName: string
): Reference[] {
  const references: Reference[] = [];

  // TypeScript Language Service 사용
  const configPath = ts.findConfigFile(projectPath, ts.sys.fileExists);
  if (!configPath) return references;

  const { config } = ts.readConfigFile(configPath, ts.sys.readFile);
  const parsedConfig = ts.parseJsonConfigFileContent(
    config,
    ts.sys,
    path.dirname(configPath)
  );

  const program = ts.createProgram(parsedConfig.fileNames, parsedConfig.options);

  for (const sourceFile of program.getSourceFiles()) {
    if (sourceFile.isDeclarationFile) continue;

    const text = sourceFile.getFullText();

    ts.forEachChild(sourceFile, function visit(node) {
      if (ts.isIdentifier(node) && node.text === symbolName) {
        const { line, character } = sourceFile.getLineAndCharacterOfPosition(
          node.getStart()
        );

        // 컨텍스트 추출
        const lineStart = text.lastIndexOf('\n', node.getStart()) + 1;
        const lineEnd = text.indexOf('\n', node.getEnd());
        const context = text.substring(lineStart, lineEnd > -1 ? lineEnd : undefined).trim();

        // 참조 종류 판별
        let kind: Reference['kind'] = 'reference';
        const parent = node.parent;

        if (ts.isImportSpecifier(parent) || ts.isImportClause(parent)) {
          kind = 'import';
        } else if (
          ts.isFunctionDeclaration(parent) ||
          ts.isClassDeclaration(parent) ||
          ts.isVariableDeclaration(parent)
        ) {
          kind = 'definition';
        }

        references.push({
          file: sourceFile.fileName,
          line: line + 1,
          column: character + 1,
          context,
          kind,
        });
      }

      ts.forEachChild(node, visit);
    });
  }

  return references;
}
```

## CLI 도구

```bash
#!/bin/bash
# scripts/search.sh

PATTERN=$1
CONTEXT=${2:-2}
TYPE=${3:-ts}

if [ -z "$PATTERN" ]; then
  echo "Usage: search.sh <pattern> [context] [type]"
  echo ""
  echo "Examples:"
  echo "  search.sh 'useState'        # Search for useState"
  echo "  search.sh 'TODO' 3 ts       # Search TODO with 3 lines context"
  exit 1
fi

echo "🔍 Searching for: $PATTERN"
echo ""

# ripgrep이 설치되어 있으면 사용
if command -v rg &> /dev/null; then
  rg --pretty -C "$CONTEXT" -t "$TYPE" "$PATTERN" .
else
  # fallback to grep
  grep -rn --include="*.$TYPE" --include="*.${TYPE}x" -C "$CONTEXT" "$PATTERN" .
fi
```

## 출력 형식

```
🔍 코드베이스 검색 완료

검색 패턴: "useAuth"
검색 범위: src/

결과: 15건

정의 (1건):
📄 src/hooks/useAuth.ts:5:1
   export function useAuth() {

참조 (12건):
📄 src/pages/Login.tsx:12:3
   const { login, user } = useAuth();
📄 src/pages/Dashboard.tsx:8:3
   const { user, logout } = useAuth();
...

임포트 (2건):
📄 src/pages/Login.tsx:2:1
   import { useAuth } from '@/hooks/useAuth';

심볼 정보:
- 종류: function
- 내보내기: ✅
- 파일: src/hooks/useAuth.ts
```

## 관련 명령어

- `/code-analyzer` - 코드 분석
- `/architecture-analyzer` - 아키텍처 분석
- `/util-debug` - 디버깅 도구
