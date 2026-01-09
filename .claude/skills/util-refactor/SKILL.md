---
name: util-refactor
description: "리팩토링 자동화 도구. 코드 변환, 이름 변경, 추출, 인라인, AST 변환. Use for refactoring automation. Keywords: refactor, rename, extract, inline, transform."
---

# Refactoring Automation

안전하고 자동화된 리팩토링 도구를 제공합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: rename-refactor
    trigger: 이름 변경 시
    role: 안전한 심볼 이름 변경

  - name: extract-refactor
    trigger: 추출 시
    role: 함수, 변수, 컴포넌트 추출

  - name: inline-refactor
    trigger: 인라인 시
    role: 변수, 함수 인라인화
```

## jscodeshift 변환

```typescript
// transforms/rename-function.ts
import { Transform, JSCodeshift, Collection } from 'jscodeshift';

interface Options {
  from: string;
  to: string;
}

const transform: Transform = (file, api, options: Options) => {
  const j: JSCodeshift = api.jscodeshift;
  const root: Collection = j(file.source);

  const { from, to } = options;

  // 함수 선언 이름 변경
  root
    .find(j.FunctionDeclaration, { id: { name: from } })
    .forEach((path) => {
      path.node.id!.name = to;
    });

  // 함수 호출 이름 변경
  root
    .find(j.CallExpression, { callee: { name: from } })
    .forEach((path) => {
      if (j.Identifier.check(path.node.callee)) {
        path.node.callee.name = to;
      }
    });

  // 변수 참조 이름 변경
  root
    .find(j.Identifier, { name: from })
    .forEach((path) => {
      // 이미 변경된 것 제외
      if (
        !j.FunctionDeclaration.check(path.parent.node) &&
        !j.CallExpression.check(path.parent.node)
      ) {
        path.node.name = to;
      }
    });

  return root.toSource({ quote: 'single' });
};

export default transform;
```

## 함수 추출

```typescript
// transforms/extract-function.ts
import { Transform, JSCodeshift } from 'jscodeshift';

interface ExtractOptions {
  startLine: number;
  endLine: number;
  functionName: string;
}

const transform: Transform = (file, api, options: ExtractOptions) => {
  const j: JSCodeshift = api.jscodeshift;
  const root = j(file.source);

  const { startLine, endLine, functionName } = options;

  // 추출할 코드 블록 찾기
  const statements: any[] = [];
  const usedVariables = new Set<string>();
  const definedVariables = new Set<string>();

  root
    .find(j.Statement)
    .filter((path) => {
      const loc = path.node.loc;
      if (!loc) return false;
      return loc.start.line >= startLine && loc.end.line <= endLine;
    })
    .forEach((path) => {
      statements.push(path.node);

      // 사용된 변수 수집
      j(path.node)
        .find(j.Identifier)
        .forEach((idPath) => {
          const parent = idPath.parent.node;
          if (
            j.VariableDeclarator.check(parent) &&
            parent.id === idPath.node
          ) {
            definedVariables.add(idPath.node.name);
          } else {
            usedVariables.add(idPath.node.name);
          }
        });
    });

  // 파라미터로 필요한 변수
  const parameters = [...usedVariables].filter(
    (v) => !definedVariables.has(v)
  );

  // 새 함수 생성
  const newFunction = j.functionDeclaration(
    j.identifier(functionName),
    parameters.map((p) => j.identifier(p)),
    j.blockStatement(statements)
  );

  // 원래 위치에 함수 호출로 대체
  const call = j.callExpression(
    j.identifier(functionName),
    parameters.map((p) => j.identifier(p))
  );

  // 첫 번째 문장 위치에 함수 선언 추가
  root
    .find(j.Statement)
    .filter((path) => {
      const loc = path.node.loc;
      return loc?.start.line === startLine;
    })
    .at(0)
    .insertBefore(newFunction);

  // 원래 문장들 제거하고 호출로 대체
  let first = true;
  root
    .find(j.Statement)
    .filter((path) => {
      const loc = path.node.loc;
      if (!loc) return false;
      return loc.start.line >= startLine && loc.end.line <= endLine;
    })
    .forEach((path) => {
      if (first) {
        path.replace(j.expressionStatement(call));
        first = false;
      } else {
        path.prune();
      }
    });

  return root.toSource();
};

export default transform;
```

## 컴포넌트 추출

```typescript
// transforms/extract-component.ts
import { Transform, JSCodeshift } from 'jscodeshift';

interface Options {
  componentName: string;
  jsxPath: string; // e.g., "return.argument.children.0"
}

const transform: Transform = (file, api, options: Options) => {
  const j: JSCodeshift = api.jscodeshift;
  const root = j(file.source);

  const { componentName } = options;

  // Props 수집을 위한 분석
  const usedProps = new Set<string>();

  // 선택된 JSX 요소 찾기 (여기서는 예시로 첫 번째 div)
  let extractedJSX: any = null;

  root.find(j.JSXElement).forEach((path, index) => {
    if (index === 0) {
      extractedJSX = path.node;

      // 사용된 props/변수 분석
      j(path.node)
        .find(j.JSXExpressionContainer)
        .forEach((expr) => {
          j(expr.node)
            .find(j.Identifier)
            .forEach((id) => {
              usedProps.add(id.node.name);
            });
        });
    }
  });

  if (!extractedJSX) return file.source;

  // 새 컴포넌트 생성
  const propsParam = usedProps.size > 0
    ? j.objectPattern(
        [...usedProps].map((p) =>
          j.objectProperty.from({
            shorthand: true,
            key: j.identifier(p),
            value: j.identifier(p),
          })
        )
      )
    : j.identifier('_props');

  const newComponent = j.variableDeclaration('const', [
    j.variableDeclarator(
      j.identifier(componentName),
      j.arrowFunctionExpression(
        [propsParam],
        j.jsxFragment(j.jsxOpeningFragment(), j.jsxClosingFragment(), [
          extractedJSX,
        ])
      )
    ),
  ]);

  // 파일 시작에 컴포넌트 추가
  root.get().node.program.body.unshift(newComponent);

  // 원래 위치를 컴포넌트 사용으로 대체
  const componentUsage = j.jsxElement(
    j.jsxOpeningElement(
      j.jsxIdentifier(componentName),
      [...usedProps].map((p) =>
        j.jsxAttribute(j.jsxIdentifier(p), j.jsxExpressionContainer(j.identifier(p)))
      ),
      true
    )
  );

  root
    .find(j.JSXElement)
    .at(0)
    .replaceWith(componentUsage);

  return root.toSource();
};

export default transform;
```

## CLI 래퍼

```bash
#!/bin/bash
# scripts/refactor.sh

COMMAND=$1
shift

case $COMMAND in
  rename)
    FROM=$1
    TO=$2
    FILES=${3:-"src/**/*.{ts,tsx}"}

    echo "🔄 Renaming $FROM → $TO"
    npx jscodeshift \
      --transform transforms/rename-function.ts \
      --extensions ts,tsx \
      --parser tsx \
      --from="$FROM" \
      --to="$TO" \
      $FILES
    ;;

  extract-function)
    FILE=$1
    START=$2
    END=$3
    NAME=$4

    echo "📤 Extracting function $NAME from lines $START-$END"
    npx jscodeshift \
      --transform transforms/extract-function.ts \
      --parser tsx \
      --startLine="$START" \
      --endLine="$END" \
      --functionName="$NAME" \
      "$FILE"
    ;;

  extract-component)
    FILE=$1
    NAME=$2

    echo "📤 Extracting component $NAME"
    npx jscodeshift \
      --transform transforms/extract-component.ts \
      --parser tsx \
      --componentName="$NAME" \
      "$FILE"
    ;;

  convert-to-arrow)
    FILES=${1:-"src/**/*.{ts,tsx}"}

    echo "🔄 Converting functions to arrow functions"
    npx jscodeshift \
      --transform @codemod/arrow-function-shorthand \
      --extensions ts,tsx \
      --parser tsx \
      $FILES
    ;;

  *)
    echo "Usage: refactor.sh <command> [args]"
    echo ""
    echo "Commands:"
    echo "  rename <from> <to> [files]"
    echo "  extract-function <file> <start> <end> <name>"
    echo "  extract-component <file> <name>"
    echo "  convert-to-arrow [files]"
    ;;
esac
```

## 출력 형식

```
🔄 리팩토링 완료

작업: rename
- 대상: getUserData → fetchUserData

변경된 파일:
✅ src/services/user.ts
   - 함수 선언 변경: line 15
   - 내보내기 변경: line 45
✅ src/pages/Profile.tsx
   - 함수 호출 변경: line 23
✅ src/hooks/useUser.ts
   - 임포트 변경: line 3
   - 함수 호출 변경: line 12

요약:
- 파일 수: 3
- 변경 위치: 6
- 오류: 0

테스트 실행 권장:
npm test -- --findRelatedTests src/services/user.ts
```

## 관련 명령어

- `/code-smell` - 코드 스멜 탐지
- `/code-complexity` - 복잡도 분석
- `/util-search` - 코드베이스 검색
