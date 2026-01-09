---
name: project-scaffold
description: "프로젝트 스캐폴딩. 기능별 모듈 생성, CRUD 보일러플레이트, 컴포넌트 템플릿. Use for scaffolding, code generation. Keywords: scaffold, generate, template, boilerplate, crud."
---

# Project Scaffolding

반복적인 코드 구조를 자동으로 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: template-engine
    trigger: 템플릿 처리 시
    role: 템플릿 렌더링 및 파일 생성

  - name: crud-generator
    trigger: CRUD 생성 시
    role: CRUD 엔드포인트 및 서비스 생성

  - name: component-factory
    trigger: 컴포넌트 생성 시
    role: UI 컴포넌트 스캐폴딩
```

## 스캐폴딩 명령어

```yaml
scaffoldCommands:
  module:
    description: "새 모듈 생성"
    usage: "scaffold module <name>"
    generates:
      - "src/modules/<name>/index.ts"
      - "src/modules/<name>/<name>.controller.ts"
      - "src/modules/<name>/<name>.service.ts"
      - "src/modules/<name>/<name>.repository.ts"
      - "src/modules/<name>/<name>.types.ts"
      - "src/modules/<name>/<name>.test.ts"

  component:
    description: "React 컴포넌트 생성"
    usage: "scaffold component <name>"
    generates:
      - "src/components/<Name>/<Name>.tsx"
      - "src/components/<Name>/<Name>.test.tsx"
      - "src/components/<Name>/<Name>.stories.tsx"
      - "src/components/<Name>/index.ts"

  api:
    description: "API 엔드포인트 생성"
    usage: "scaffold api <resource>"
    generates:
      - "src/api/<resource>/route.ts"
      - "src/api/<resource>/handler.ts"
      - "src/api/<resource>/schema.ts"
```

## 모듈 템플릿

```typescript
// templates/module/controller.ts.template
import { Router, Request, Response, NextFunction } from 'express';
import { {{PascalCase}}Service } from './{{kebabCase}}.service';
import { Create{{PascalCase}}Schema, Update{{PascalCase}}Schema } from './{{kebabCase}}.types';
import { validate } from '@/middleware/validate';
import { asyncHandler } from '@/utils/asyncHandler';

const router = Router();
const service = new {{PascalCase}}Service();

// GET /{{kebabCase}}s
router.get(
  '/',
  asyncHandler(async (req: Request, res: Response) => {
    const { page, limit, ...filters } = req.query;
    const result = await service.findAll({
      page: Number(page) || 1,
      limit: Number(limit) || 20,
      filters,
    });
    res.json(result);
  })
);

// GET /{{kebabCase}}s/:id
router.get(
  '/:id',
  asyncHandler(async (req: Request, res: Response) => {
    const result = await service.findById(req.params.id);
    if (!result) {
      return res.status(404).json({ error: '{{PascalCase}} not found' });
    }
    res.json(result);
  })
);

// POST /{{kebabCase}}s
router.post(
  '/',
  validate(Create{{PascalCase}}Schema),
  asyncHandler(async (req: Request, res: Response) => {
    const result = await service.create(req.body);
    res.status(201).json(result);
  })
);

// PATCH /{{kebabCase}}s/:id
router.patch(
  '/:id',
  validate(Update{{PascalCase}}Schema),
  asyncHandler(async (req: Request, res: Response) => {
    const result = await service.update(req.params.id, req.body);
    res.json(result);
  })
);

// DELETE /{{kebabCase}}s/:id
router.delete(
  '/:id',
  asyncHandler(async (req: Request, res: Response) => {
    await service.delete(req.params.id);
    res.status(204).send();
  })
);

export default router;
```

```typescript
// templates/module/service.ts.template
import { {{PascalCase}}Repository } from './{{kebabCase}}.repository';
import { Create{{PascalCase}}Input, Update{{PascalCase}}Input, {{PascalCase}} } from './{{kebabCase}}.types';

export class {{PascalCase}}Service {
  private repository: {{PascalCase}}Repository;

  constructor() {
    this.repository = new {{PascalCase}}Repository();
  }

  async findAll(options: {
    page: number;
    limit: number;
    filters?: Record<string, unknown>;
  }): Promise<{ data: {{PascalCase}}[]; total: number }> {
    const { page, limit, filters } = options;
    const skip = (page - 1) * limit;

    const [data, total] = await Promise.all([
      this.repository.findMany({ skip, take: limit, where: filters }),
      this.repository.count({ where: filters }),
    ]);

    return { data, total };
  }

  async findById(id: string): Promise<{{PascalCase}} | null> {
    return this.repository.findById(id);
  }

  async create(input: Create{{PascalCase}}Input): Promise<{{PascalCase}}> {
    return this.repository.create(input);
  }

  async update(id: string, input: Update{{PascalCase}}Input): Promise<{{PascalCase}}> {
    const existing = await this.findById(id);
    if (!existing) {
      throw new Error('{{PascalCase}} not found');
    }
    return this.repository.update(id, input);
  }

  async delete(id: string): Promise<void> {
    const existing = await this.findById(id);
    if (!existing) {
      throw new Error('{{PascalCase}} not found');
    }
    await this.repository.delete(id);
  }
}
```

## React 컴포넌트 템플릿

```tsx
// templates/component/Component.tsx.template
import { forwardRef } from 'react';
import { cn } from '@/lib/utils';

export interface {{PascalCase}}Props extends React.HTMLAttributes<HTMLDivElement> {
  /** Variant style */
  variant?: 'default' | 'outline' | 'ghost';
  /** Size */
  size?: 'sm' | 'md' | 'lg';
}

export const {{PascalCase}} = forwardRef<HTMLDivElement, {{PascalCase}}Props>(
  ({ className, variant = 'default', size = 'md', children, ...props }, ref) => {
    return (
      <div
        ref={ref}
        className={cn(
          '{{kebabCase}}',
          `{{kebabCase}}--${variant}`,
          `{{kebabCase}}--${size}`,
          className
        )}
        {...props}
      >
        {children}
      </div>
    );
  }
);

{{PascalCase}}.displayName = '{{PascalCase}}';
```

```tsx
// templates/component/Component.test.tsx.template
import { render, screen } from '@testing-library/react';
import { {{PascalCase}} } from './{{PascalCase}}';

describe('{{PascalCase}}', () => {
  it('renders children', () => {
    render(<{{PascalCase}}>Test content</{{PascalCase}}>);
    expect(screen.getByText('Test content')).toBeInTheDocument();
  });

  it('applies variant class', () => {
    const { container } = render(<{{PascalCase}} variant="outline" />);
    expect(container.firstChild).toHaveClass('{{kebabCase}}--outline');
  });

  it('applies size class', () => {
    const { container } = render(<{{PascalCase}} size="lg" />);
    expect(container.firstChild).toHaveClass('{{kebabCase}}--lg');
  });

  it('forwards ref', () => {
    const ref = { current: null };
    render(<{{PascalCase}} ref={ref} />);
    expect(ref.current).toBeInstanceOf(HTMLDivElement);
  });
});
```

## 스캐폴딩 스크립트

```typescript
// scripts/scaffold.ts
import { mkdir, writeFile } from 'fs/promises';
import { join } from 'path';
import Handlebars from 'handlebars';

interface ScaffoldConfig {
  type: 'module' | 'component' | 'api';
  name: string;
  outputDir: string;
}

async function scaffold(config: ScaffoldConfig) {
  const { type, name, outputDir } = config;

  // Name transformations
  const context = {
    name,
    PascalCase: toPascalCase(name),
    camelCase: toCamelCase(name),
    kebabCase: toKebabCase(name),
    UPPER_CASE: name.toUpperCase(),
  };

  // Get templates for type
  const templates = await getTemplates(type);

  // Generate files
  for (const template of templates) {
    const content = Handlebars.compile(template.content)(context);
    const filePath = join(outputDir, template.fileName.replace(/\{\{.*\}\}/g, name));

    await mkdir(join(filePath, '..'), { recursive: true });
    await writeFile(filePath, content);

    console.log(`✅ Created: ${filePath}`);
  }
}
```

## 출력 형식

```
📦 스캐폴딩 완료

타입: Module
이름: user

생성된 파일:
- src/modules/user/index.ts
- src/modules/user/user.controller.ts
- src/modules/user/user.service.ts
- src/modules/user/user.repository.ts
- src/modules/user/user.types.ts
- src/modules/user/user.test.ts

포함된 기능:
✅ CRUD 엔드포인트
✅ 서비스 계층
✅ 리포지토리 패턴
✅ 입력 검증
✅ 타입 정의
✅ 단위 테스트

다음 단계:
1. types.ts에서 스키마 정의
2. repository.ts에서 DB 연동
3. 테스트 작성 및 실행
```

## 관련 명령어

- `/project-init` - 프로젝트 초기화
- `/code-generator` - 코드 생성
- `/test-unit` - 단위 테스트
