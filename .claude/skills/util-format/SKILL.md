---
name: util-format
description: "코드 포맷팅 자동화. Prettier, ESLint, EditorConfig, 자동 포맷 설정. Use for code formatting. Keywords: format, prettier, eslint, lint, style."
---

# Code Formatting

코드 포맷팅을 자동화하고 일관된 스타일을 유지합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: config-generator
    trigger: 설정 생성 시
    role: Prettier, ESLint 설정 자동 생성

  - name: style-enforcer
    trigger: 스타일 검사 시
    role: 코드 스타일 위반 검출

  - name: auto-fixer
    trigger: 자동 수정 시
    role: 포맷팅 및 린트 오류 자동 수정
```

## Prettier 설정

```javascript
// prettier.config.js
/** @type {import('prettier').Config} */
module.exports = {
  // 기본 설정
  printWidth: 100,
  tabWidth: 2,
  useTabs: false,
  semi: true,
  singleQuote: true,
  quoteProps: 'as-needed',

  // JSX
  jsxSingleQuote: false,

  // Trailing comma
  trailingComma: 'es5',

  // Bracket
  bracketSpacing: true,
  bracketSameLine: false,

  // Arrow function
  arrowParens: 'always',

  // 파일별 설정
  overrides: [
    {
      files: '*.json',
      options: {
        printWidth: 80,
      },
    },
    {
      files: '*.md',
      options: {
        proseWrap: 'preserve',
      },
    },
    {
      files: ['*.yaml', '*.yml'],
      options: {
        tabWidth: 2,
        singleQuote: false,
      },
    },
  ],

  // 플러그인
  plugins: [
    'prettier-plugin-organize-imports',
    'prettier-plugin-tailwindcss',
  ],
};
```

## ESLint 설정

```javascript
// eslint.config.js (ESLint 9+ Flat Config)
import js from '@eslint/js';
import typescript from '@typescript-eslint/eslint-plugin';
import typescriptParser from '@typescript-eslint/parser';
import prettier from 'eslint-config-prettier';
import react from 'eslint-plugin-react';
import reactHooks from 'eslint-plugin-react-hooks';
import importPlugin from 'eslint-plugin-import';

export default [
  js.configs.recommended,
  {
    files: ['**/*.{ts,tsx}'],
    languageOptions: {
      parser: typescriptParser,
      parserOptions: {
        project: './tsconfig.json',
      },
    },
    plugins: {
      '@typescript-eslint': typescript,
      'react': react,
      'react-hooks': reactHooks,
      'import': importPlugin,
    },
    rules: {
      // TypeScript
      '@typescript-eslint/no-unused-vars': ['error', { argsIgnorePattern: '^_' }],
      '@typescript-eslint/explicit-function-return-type': 'off',
      '@typescript-eslint/no-explicit-any': 'warn',
      '@typescript-eslint/prefer-nullish-coalescing': 'error',
      '@typescript-eslint/prefer-optional-chain': 'error',

      // React
      'react/react-in-jsx-scope': 'off',
      'react/prop-types': 'off',
      'react-hooks/rules-of-hooks': 'error',
      'react-hooks/exhaustive-deps': 'warn',

      // Import
      'import/order': [
        'error',
        {
          groups: [
            'builtin',
            'external',
            'internal',
            'parent',
            'sibling',
            'index',
          ],
          'newlines-between': 'always',
          alphabetize: { order: 'asc' },
        },
      ],
      'import/no-duplicates': 'error',

      // General
      'no-console': ['warn', { allow: ['warn', 'error'] }],
      'prefer-const': 'error',
      'no-var': 'error',
    },
  },
  prettier,
  {
    ignores: ['dist/', 'node_modules/', 'coverage/', '*.min.js'],
  },
];
```

## EditorConfig

```ini
# .editorconfig
root = true

[*]
charset = utf-8
end_of_line = lf
indent_style = space
indent_size = 2
insert_final_newline = true
trim_trailing_whitespace = true

[*.md]
trim_trailing_whitespace = false

[*.{yml,yaml}]
indent_size = 2

[Makefile]
indent_style = tab

[*.go]
indent_style = tab
indent_size = 4
```

## VS Code 설정

```json
// .vscode/settings.json
{
  "editor.defaultFormatter": "esbenp.prettier-vscode",
  "editor.formatOnSave": true,
  "editor.formatOnPaste": false,
  "editor.codeActionsOnSave": {
    "source.fixAll.eslint": "explicit",
    "source.organizeImports": "explicit"
  },
  "eslint.validate": [
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact"
  ],
  "[typescript]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  },
  "[typescriptreact]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  },
  "[json]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode"
  },
  "[markdown]": {
    "editor.defaultFormatter": "esbenp.prettier-vscode",
    "editor.wordWrap": "on"
  }
}
```

## Git Hooks (lint-staged)

```json
// package.json
{
  "scripts": {
    "lint": "eslint . --ext .ts,.tsx",
    "lint:fix": "eslint . --ext .ts,.tsx --fix",
    "format": "prettier --write .",
    "format:check": "prettier --check .",
    "prepare": "husky"
  },
  "lint-staged": {
    "*.{ts,tsx}": [
      "eslint --fix",
      "prettier --write"
    ],
    "*.{json,md,yml,yaml}": [
      "prettier --write"
    ]
  }
}
```

```bash
# .husky/pre-commit
npx lint-staged
```

## 포맷 검사 스크립트

```bash
#!/bin/bash
# scripts/check-format.sh

echo "🔍 코드 포맷 검사..."

ERRORS=0

# Prettier 검사
echo "📋 Prettier 검사..."
if ! npx prettier --check .; then
  echo "❌ Prettier 오류 발견"
  ERRORS=$((ERRORS + 1))
fi

# ESLint 검사
echo "📋 ESLint 검사..."
if ! npx eslint . --ext .ts,.tsx; then
  echo "❌ ESLint 오류 발견"
  ERRORS=$((ERRORS + 1))
fi

# EditorConfig 검사
echo "📋 EditorConfig 검사..."
if command -v ec &> /dev/null; then
  if ! ec; then
    echo "⚠️ EditorConfig 경고"
  fi
fi

# 결과
echo ""
if [ $ERRORS -eq 0 ]; then
  echo "✅ 모든 포맷 검사 통과!"
else
  echo "❌ $ERRORS 개 오류 발견"
  echo "💡 npm run format && npm run lint:fix 실행하세요"
  exit 1
fi
```

## 출력 형식

```
🎨 코드 포맷팅 설정 완료

도구 구성:
✅ Prettier (코드 포맷팅)
✅ ESLint (코드 린팅)
✅ EditorConfig (에디터 설정)
✅ lint-staged (커밋 시 자동 포맷)

Prettier 설정:
- printWidth: 100
- singleQuote: true
- trailingComma: es5
- semi: true

ESLint 규칙:
- TypeScript strict
- React hooks
- Import order

Git Hooks:
✅ pre-commit: lint-staged

VS Code 설정:
✅ formatOnSave: true
✅ fixAll.eslint: true

명령어:
npm run format    # 전체 포맷팅
npm run lint      # 린트 검사
npm run lint:fix  # 린트 자동 수정
```

## 관련 명령어

- `/code-smell` - 코드 스멜 탐지
- `/util-commit` - 커밋 관리
- `/project-init` - 프로젝트 초기화
