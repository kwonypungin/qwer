---
name: ai-rag
description: "RAG 시스템 구축. 벡터 데이터베이스, 임베딩, 검색 증강 생성, 청킹 전략. Use for RAG implementation. Keywords: rag, vector, embedding, retrieval, langchain."
---

# RAG System Implementation

검색 증강 생성(RAG) 시스템을 구축합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: chunking-designer
    trigger: 청킹 설계 시
    role: 문서 분할 전략 설계

  - name: embedding-optimizer
    trigger: 임베딩 최적화 시
    role: 임베딩 모델 선택 및 최적화

  - name: retrieval-tuner
    trigger: 검색 튜닝 시
    role: 검색 품질 최적화
```

## RAG 파이프라인

```typescript
// src/rag/pipeline.ts
import { OpenAIEmbeddings } from '@langchain/openai';
import { Pinecone } from '@pinecone-database/pinecone';

interface Document {
  id: string;
  content: string;
  metadata: Record<string, any>;
}

interface RetrievalResult {
  documents: Document[];
  scores: number[];
}

export class RAGPipeline {
  private embeddings: OpenAIEmbeddings;
  private vectorStore: Pinecone;
  private indexName: string;

  constructor(config: { indexName: string }) {
    this.embeddings = new OpenAIEmbeddings({
      model: 'text-embedding-3-small',
    });
    this.vectorStore = new Pinecone();
    this.indexName = config.indexName;
  }

  // 문서 인덱싱
  async indexDocuments(documents: Document[]): Promise<void> {
    const index = this.vectorStore.Index(this.indexName);

    // 청킹
    const chunks = documents.flatMap((doc) =>
      this.chunkDocument(doc.content, doc.metadata)
    );

    // 임베딩 생성
    const vectors = await Promise.all(
      chunks.map(async (chunk, i) => ({
        id: `${chunk.metadata.docId}-${i}`,
        values: await this.embeddings.embedQuery(chunk.content),
        metadata: {
          ...chunk.metadata,
          text: chunk.content,
        },
      }))
    );

    // 벡터 저장
    await index.upsert(vectors);
  }

  // 검색
  async retrieve(query: string, topK = 5): Promise<RetrievalResult> {
    const index = this.vectorStore.Index(this.indexName);

    // 쿼리 임베딩
    const queryEmbedding = await this.embeddings.embedQuery(query);

    // 유사도 검색
    const results = await index.query({
      vector: queryEmbedding,
      topK,
      includeMetadata: true,
    });

    return {
      documents: results.matches.map((m) => ({
        id: m.id,
        content: m.metadata?.text as string,
        metadata: m.metadata || {},
      })),
      scores: results.matches.map((m) => m.score || 0),
    };
  }

  // RAG 쿼리
  async query(question: string): Promise<string> {
    // 1. 관련 문서 검색
    const { documents } = await this.retrieve(question);

    // 2. 컨텍스트 구성
    const context = documents
      .map((d, i) => `[${i + 1}] ${d.content}`)
      .join('\n\n');

    // 3. LLM 호출
    const response = await this.generateAnswer(question, context);

    return response;
  }

  private chunkDocument(
    content: string,
    metadata: Record<string, any>
  ): Array<{ content: string; metadata: Record<string, any> }> {
    // 청킹 전략: Recursive Character Text Splitter
    const chunkSize = 1000;
    const chunkOverlap = 200;
    const separators = ['\n\n', '\n', '. ', ' ', ''];

    const chunks: string[] = [];
    let currentChunk = '';

    const sentences = content.split(/(?<=[.!?])\s+/);

    for (const sentence of sentences) {
      if ((currentChunk + sentence).length > chunkSize) {
        if (currentChunk) {
          chunks.push(currentChunk.trim());
        }
        currentChunk = sentence;
      } else {
        currentChunk += ' ' + sentence;
      }
    }

    if (currentChunk) {
      chunks.push(currentChunk.trim());
    }

    return chunks.map((chunk) => ({
      content: chunk,
      metadata,
    }));
  }

  private async generateAnswer(question: string, context: string): Promise<string> {
    const prompt = `Based on the following context, answer the question.
If the answer is not in the context, say "I don't have enough information."

Context:
${context}

Question: ${question}

Answer:`;

    // LLM 호출 (구현 필요)
    return '';
  }
}
```

## 하이브리드 검색

```typescript
// src/rag/hybrid-search.ts
interface HybridSearchConfig {
  vectorWeight: number;  // 0.0 - 1.0
  keywordWeight: number; // 0.0 - 1.0
}

export class HybridSearch {
  private config: HybridSearchConfig;

  constructor(config: HybridSearchConfig = { vectorWeight: 0.7, keywordWeight: 0.3 }) {
    this.config = config;
  }

  async search(
    query: string,
    vectorResults: RetrievalResult,
    keywordResults: RetrievalResult
  ): Promise<RetrievalResult> {
    // RRF (Reciprocal Rank Fusion)
    const scoreMap = new Map<string, number>();

    // 벡터 검색 결과 점수
    vectorResults.documents.forEach((doc, rank) => {
      const rrf = this.config.vectorWeight / (60 + rank);
      scoreMap.set(doc.id, (scoreMap.get(doc.id) || 0) + rrf);
    });

    // 키워드 검색 결과 점수
    keywordResults.documents.forEach((doc, rank) => {
      const rrf = this.config.keywordWeight / (60 + rank);
      scoreMap.set(doc.id, (scoreMap.get(doc.id) || 0) + rrf);
    });

    // 점수순 정렬
    const sorted = [...scoreMap.entries()].sort((a, b) => b[1] - a[1]);

    // 문서 매핑
    const allDocs = new Map([
      ...vectorResults.documents.map((d) => [d.id, d] as const),
      ...keywordResults.documents.map((d) => [d.id, d] as const),
    ]);

    return {
      documents: sorted.map(([id]) => allDocs.get(id)!),
      scores: sorted.map(([, score]) => score),
    };
  }
}
```

## 리랭킹

```typescript
// src/rag/reranker.ts
export class Reranker {
  // Cross-encoder 기반 리랭킹
  async rerank(
    query: string,
    documents: Document[],
    topK: number
  ): Promise<Document[]> {
    // 각 문서에 대해 쿼리와의 관련성 점수 계산
    const scoredDocs = await Promise.all(
      documents.map(async (doc) => ({
        doc,
        score: await this.computeRelevanceScore(query, doc.content),
      }))
    );

    // 점수순 정렬 후 상위 K개 반환
    return scoredDocs
      .sort((a, b) => b.score - a.score)
      .slice(0, topK)
      .map((item) => item.doc);
  }

  private async computeRelevanceScore(query: string, document: string): Promise<number> {
    // Cross-encoder API 호출 또는 로컬 모델 사용
    // 예: Cohere Rerank, BGE Reranker
    return 0;
  }
}
```

## 컨텍스트 압축

```typescript
// src/rag/context-compression.ts
export class ContextCompressor {
  // 관련 문장만 추출
  async compress(
    query: string,
    documents: Document[],
    maxTokens: number
  ): Promise<string> {
    const relevantSentences: Array<{ text: string; score: number }> = [];

    for (const doc of documents) {
      const sentences = doc.content.split(/(?<=[.!?])\s+/);

      for (const sentence of sentences) {
        const score = await this.computeSimilarity(query, sentence);
        if (score > 0.5) {
          relevantSentences.push({ text: sentence, score });
        }
      }
    }

    // 점수순 정렬
    relevantSentences.sort((a, b) => b.score - a.score);

    // 토큰 제한 내에서 문장 선택
    let result = '';
    let tokenCount = 0;

    for (const { text } of relevantSentences) {
      const tokens = this.estimateTokens(text);
      if (tokenCount + tokens > maxTokens) break;
      result += text + ' ';
      tokenCount += tokens;
    }

    return result.trim();
  }

  private async computeSimilarity(a: string, b: string): Promise<number> {
    // 임베딩 유사도 계산
    return 0;
  }

  private estimateTokens(text: string): number {
    // 대략적인 토큰 수 추정 (영어: 4문자 = 1토큰)
    return Math.ceil(text.length / 4);
  }
}
```

## 출력 형식

```
🔍 RAG 시스템 설정 완료

구성:
├── 임베딩 모델: text-embedding-3-small
├── 벡터 DB: Pinecone
├── 청킹: Recursive (1000자, 200자 오버랩)
└── 검색: 하이브리드 (벡터 70% + 키워드 30%)

인덱스:
- 이름: my-knowledge-base
- 문서 수: 1,234
- 청크 수: 5,678
- 차원: 1536

검색 파이프라인:
1. 쿼리 임베딩 생성
2. 벡터 유사도 검색 (top-20)
3. 키워드 검색 (BM25)
4. 하이브리드 융합 (RRF)
5. 리랭킹 (top-5)
6. 컨텍스트 압축
7. LLM 답변 생성

API:
POST /api/rag/query
POST /api/rag/index
GET  /api/rag/status
```

## 관련 명령어

- `/ai-prompt` - 프롬프트 엔지니어링
- `/ai-agent` - AI 에이전트
- `/data-pipeline` - 데이터 파이프라인
