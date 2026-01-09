---
name: mcp-firecrawl
description: "Firecrawl MCP 통합. 웹 스크래핑, URL 콘텐츠 분석, 구조화된 데이터 추출, 사이트맵 크롤링. Use for web scraping. Keywords: firecrawl, scraping, crawl, web, extract, url."
---

# Firecrawl MCP Integration

웹 콘텐츠를 크롤링하고 구조화된 데이터로 추출합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: url-analyzer
    trigger: URL 분석 시
    role: 페이지 구조 및 콘텐츠 분석

  - name: data-extractor
    trigger: 데이터 추출 시
    role: 구조화된 데이터 추출

  - name: content-processor
    trigger: 콘텐츠 처리 시
    role: 마크다운 변환 및 정제
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "firecrawl": {
      "command": "npx",
      "args": ["-y", "@anthropic/firecrawl-mcp"],
      "env": {
        "FIRECRAWL_API_KEY": "${FIRECRAWL_API_KEY}"
      }
    }
  }
}
```

## 크롤링 패턴

```typescript
// src/firecrawl/types.ts
interface CrawlOptions {
  url: string;
  mode: 'single' | 'sitemap' | 'deep';
  maxPages?: number;
  includePatterns?: string[];
  excludePatterns?: string[];
  extractSchema?: ExtractSchema;
  outputFormat: 'markdown' | 'html' | 'text' | 'json';
  waitForSelector?: string;
  javascript?: boolean;
}

interface ExtractSchema {
  [key: string]: {
    selector: string;
    type: 'text' | 'html' | 'attribute' | 'list';
    attribute?: string;
    transform?: 'trim' | 'lowercase' | 'number' | 'date';
  };
}

interface CrawlResult {
  url: string;
  title: string;
  content: string;
  metadata: {
    description?: string;
    keywords?: string[];
    author?: string;
    publishedDate?: Date;
  };
  links: string[];
  extractedData?: Record<string, any>;
  screenshot?: string;
}
```

## 사용 시나리오

```typescript
// src/firecrawl/scenarios.ts

// 1. 문서 사이트 크롤링
const docsCrawl: CrawlOptions = {
  url: 'https://docs.example.com',
  mode: 'sitemap',
  maxPages: 100,
  includePatterns: ['/docs/**', '/api/**'],
  excludePatterns: ['/blog/**', '/changelog/**'],
  outputFormat: 'markdown'
};

// 2. 제품 정보 추출
const productExtract: CrawlOptions = {
  url: 'https://shop.example.com/product/123',
  mode: 'single',
  extractSchema: {
    name: { selector: 'h1.product-title', type: 'text' },
    price: { selector: '.price', type: 'text', transform: 'number' },
    description: { selector: '.description', type: 'text' },
    images: { selector: '.product-image img', type: 'list', attribute: 'src' },
    reviews: { selector: '.review-count', type: 'text', transform: 'number' }
  },
  outputFormat: 'json'
};

// 3. 블로그 글 수집
const blogCrawl: CrawlOptions = {
  url: 'https://blog.example.com',
  mode: 'deep',
  maxPages: 50,
  includePatterns: ['/posts/**', '/articles/**'],
  extractSchema: {
    title: { selector: 'h1', type: 'text' },
    author: { selector: '.author-name', type: 'text' },
    date: { selector: 'time', type: 'attribute', attribute: 'datetime' },
    content: { selector: 'article', type: 'html' },
    tags: { selector: '.tag', type: 'list' }
  },
  outputFormat: 'markdown'
};

// 4. API 문서 추출
const apiDocsCrawl: CrawlOptions = {
  url: 'https://api.example.com/docs',
  mode: 'sitemap',
  maxPages: 200,
  includePatterns: ['/v1/**', '/reference/**'],
  extractSchema: {
    endpoint: { selector: '.endpoint', type: 'text' },
    method: { selector: '.method', type: 'text' },
    description: { selector: '.description', type: 'text' },
    parameters: { selector: '.param-table', type: 'html' },
    response: { selector: '.response-example', type: 'text' }
  },
  outputFormat: 'json'
};
```

## 콘텐츠 처리

```typescript
// src/firecrawl/processor.ts
import TurndownService from 'turndown';

class ContentProcessor {
  private turndown: TurndownService;

  constructor() {
    this.turndown = new TurndownService({
      headingStyle: 'atx',
      codeBlockStyle: 'fenced',
      bulletListMarker: '-'
    });

    // 코드 블록 처리
    this.turndown.addRule('codeBlock', {
      filter: ['pre'],
      replacement: (content, node) => {
        const lang = (node as Element).querySelector('code')?.className
          ?.replace('language-', '') || '';
        return `\n\`\`\`${lang}\n${content.trim()}\n\`\`\`\n`;
      }
    });
  }

  // HTML을 마크다운으로 변환
  htmlToMarkdown(html: string): string {
    return this.turndown.turndown(html);
  }

  // 불필요한 요소 제거
  cleanContent(content: string): string {
    return content
      // 광고, 네비게이션 등 제거
      .replace(/<nav[^>]*>[\s\S]*?<\/nav>/gi, '')
      .replace(/<footer[^>]*>[\s\S]*?<\/footer>/gi, '')
      .replace(/<aside[^>]*>[\s\S]*?<\/aside>/gi, '')
      .replace(/<!-- [\s\S]*? -->/g, '')
      // 스크립트, 스타일 제거
      .replace(/<script[^>]*>[\s\S]*?<\/script>/gi, '')
      .replace(/<style[^>]*>[\s\S]*?<\/style>/gi, '')
      .trim();
  }

  // 링크 추출
  extractLinks(html: string, baseUrl: string): string[] {
    const linkRegex = /href=["']([^"']+)["']/gi;
    const links: string[] = [];
    let match;

    while ((match = linkRegex.exec(html)) !== null) {
      try {
        const url = new URL(match[1], baseUrl);
        if (url.origin === new URL(baseUrl).origin) {
          links.push(url.href);
        }
      } catch {}
    }

    return [...new Set(links)];
  }

  // 메타데이터 추출
  extractMetadata(html: string): Record<string, string> {
    const metadata: Record<string, string> = {};
    const metaRegex = /<meta[^>]+(?:name|property)=["']([^"']+)["'][^>]+content=["']([^"']+)["']/gi;

    let match;
    while ((match = metaRegex.exec(html)) !== null) {
      metadata[match[1]] = match[2];
    }

    // title 추출
    const titleMatch = html.match(/<title[^>]*>([^<]+)<\/title>/i);
    if (titleMatch) {
      metadata['title'] = titleMatch[1].trim();
    }

    return metadata;
  }
}

export const contentProcessor = new ContentProcessor();
```

## 데이터 저장

```typescript
// src/firecrawl/storage.ts
import { writeFileSync, mkdirSync, existsSync } from 'fs';
import { join } from 'path';

class CrawlStorage {
  private baseDir: string;

  constructor(baseDir: string = './crawled-data') {
    this.baseDir = baseDir;
    if (!existsSync(baseDir)) {
      mkdirSync(baseDir, { recursive: true });
    }
  }

  save(result: CrawlResult, format: 'json' | 'md'): string {
    const slug = this.urlToSlug(result.url);
    const filename = `${slug}.${format}`;
    const filepath = join(this.baseDir, filename);

    if (format === 'json') {
      writeFileSync(filepath, JSON.stringify(result, null, 2));
    } else {
      const md = this.resultToMarkdown(result);
      writeFileSync(filepath, md);
    }

    return filepath;
  }

  private urlToSlug(url: string): string {
    return url
      .replace(/https?:\/\//, '')
      .replace(/[^a-zA-Z0-9]/g, '-')
      .replace(/-+/g, '-')
      .slice(0, 100);
  }

  private resultToMarkdown(result: CrawlResult): string {
    return `---
url: ${result.url}
title: ${result.title}
crawledAt: ${new Date().toISOString()}
---

# ${result.title}

${result.content}

---

## Metadata

${Object.entries(result.metadata)
  .map(([k, v]) => `- **${k}**: ${v}`)
  .join('\n')}
`;
  }
}

export const crawlStorage = new CrawlStorage();
```

## 출력 형식

```
🕷️ Firecrawl 크롤링 완료

URL: https://docs.nextjs.org
모드: sitemap
페이지 수: 127개

크롤링 결과:
├── 총 페이지: 127개
├── 성공: 124개
├── 실패: 3개
└── 소요 시간: 45초

추출된 콘텐츠:
┌─────────────────────────────────────────┐
│ App Router                              │
│ 경로: /docs/app                         │
│ 단어 수: 2,450                          │
│ 코드 블록: 15개                         │
├─────────────────────────────────────────┤
│ Server Components                       │
│ 경로: /docs/app/server-components       │
│ 단어 수: 1,820                          │
│ 코드 블록: 12개                         │
└─────────────────────────────────────────┘

저장 위치:
./crawled-data/
├── docs-nextjs-org-app.md
├── docs-nextjs-org-server-components.md
└── index.json (메타데이터)

다음 단계:
- `/mcp-context7`으로 문서 인덱싱
- `/ai-rag`로 RAG 시스템 구축
```

## 관련 명령어

- `/mcp-context7` - 문서 조회
- `/ai-rag` - RAG 시스템
- `/data-pipeline` - 데이터 파이프라인
