---
name: vector-db-configurator
description: 벡터 데이터베이스 설정. Pinecone, Weaviate, 임베딩 저장.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "벡터 검색 필요 시"
  - condition: "임베딩 저장 시"
  - condition: "시맨틱 검색 구현 시"
runInBackground: true
---

# Vector DB Configurator

벡터 데이터베이스를 설정합니다.

## 자동 실행 조건
- 벡터 검색 구현
- 임베딩 저장
- RAG 시스템 구축

## 벡터 DB 옵션
| DB | Type | Use Case |
|----|------|----------|
| Pinecone | Managed | Production |
| Weaviate | Self-hosted | Flexible |
| Chroma | Embedded | Development |
| pgvector | Extension | PostgreSQL |

## 임베딩 생성
```python
from openai import OpenAI
embeddings = client.embeddings.create(
    model="text-embedding-3-small",
    input=texts
)
```

## 검색
```python
results = index.query(
    vector=query_embedding,
    top_k=10,
    include_metadata=True
)
```

## 인덱스 설정
- Dimension size
- Distance metric (cosine, dot)
- Metadata filtering
