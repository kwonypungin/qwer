---
name: rag-builder
description: RAG 시스템 구축. 검색 증강 생성, 청킹, 컨텍스트 관리.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "RAG 구현 시"
  - condition: "문서 검색 AI 시"
  - condition: "지식 기반 챗봇 시"
runInBackground: true
---

# RAG Builder

RAG 시스템을 구축합니다.

## 자동 실행 조건
- RAG 파이프라인 구축
- 문서 기반 AI
- 지식 검색

## RAG 파이프라인
```
Documents → Chunking → Embedding → Vector DB
                                       ↓
Query → Embedding → Search → Context → LLM → Response
```

## 청킹 전략
| Strategy | Size | Overlap |
|----------|------|---------|
| Fixed | 512 tokens | 50 |
| Semantic | Variable | N/A |
| Recursive | Adaptive | Variable |

## LangChain
```python
from langchain.chains import RetrievalQA

qa = RetrievalQA.from_chain_type(
    llm=llm,
    retriever=vectorstore.as_retriever(),
    chain_type="stuff"
)
answer = qa.run(question)
```

## 최적화
- Reranking
- Hybrid search
- Query expansion
- Metadata filtering
