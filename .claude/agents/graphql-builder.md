---
name: graphql-builder
description: GraphQL API 구축. 스키마, 리졸버, DataLoader 구현.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "GraphQL 구현 시"
  - condition: "스키마 추가 시"
  - condition: "리졸버 작성 시"
runInBackground: true
---

# GraphQL Builder

GraphQL API를 구축합니다.

## 자동 실행 조건
- GraphQL 스키마 정의
- 리졸버 구현
- N+1 문제 해결

## 스키마 정의
```graphql
type User {
  id: ID!
  name: String!
  email: String!
  posts: [Post!]!
}

type Query {
  user(id: ID!): User
  users: [User!]!
}

type Mutation {
  createUser(input: CreateUserInput!): User!
}
```

## 리졸버 패턴
```typescript
const resolvers = {
  Query: {
    user: (_, { id }) => userService.findById(id),
  },
  User: {
    posts: (user) => postLoader.load(user.id),
  },
};
```

## DataLoader
- Batching
- Caching
- N+1 문제 해결

## 출력
```
src/graphql/
├── schema/
├── resolvers/
└── loaders/
```
