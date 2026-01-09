---
name: doc-architecture
description: "아키텍처 문서 생성. 시스템 설계, 컴포넌트 다이어그램, 데이터 흐름, 기술 결정 기록. Use for architecture documentation. Keywords: architecture, design, diagram, documentation, system-design."
---

# Architecture Documentation

시스템 아키텍처를 문서화하고 다이어그램을 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: system-analyzer
    trigger: 시스템 분석 시
    role: 코드베이스에서 아키텍처 추출

  - name: diagram-generator
    trigger: 다이어그램 생성 시
    role: Mermaid/PlantUML 다이어그램 생성

  - name: doc-writer
    trigger: 문서 작성 시
    role: 아키텍처 문서 작성
```

## 아키텍처 문서 템플릿

```markdown
# System Architecture

## Overview

시스템의 전체적인 아키텍처 개요

## System Context

### C4 - Level 1: System Context

\`\`\`mermaid
C4Context
    title System Context Diagram

    Person(user, "User", "Application user")
    System(system, "My System", "Main application")
    System_Ext(email, "Email Service", "Sends emails")
    System_Ext(payment, "Payment Gateway", "Processes payments")

    Rel(user, system, "Uses")
    Rel(system, email, "Sends emails via")
    Rel(system, payment, "Processes payments via")
\`\`\`

### C4 - Level 2: Container Diagram

\`\`\`mermaid
C4Container
    title Container Diagram

    Person(user, "User")

    Container_Boundary(app, "Application") {
        Container(web, "Web App", "React", "User interface")
        Container(api, "API", "Node.js", "REST API")
        Container(worker, "Worker", "Node.js", "Background jobs")
        ContainerDb(db, "Database", "PostgreSQL", "Stores data")
        ContainerDb(cache, "Cache", "Redis", "Caches data")
    }

    Rel(user, web, "Uses", "HTTPS")
    Rel(web, api, "Calls", "REST/JSON")
    Rel(api, db, "Reads/Writes")
    Rel(api, cache, "Reads/Writes")
    Rel(api, worker, "Queues jobs")
    Rel(worker, db, "Reads/Writes")
\`\`\`

## Component Architecture

### API Layer

\`\`\`mermaid
graph TB
    subgraph "API Layer"
        Router[Router]
        Auth[Auth Middleware]
        Validation[Validation]
        Controller[Controllers]
    end

    subgraph "Service Layer"
        UserService[User Service]
        OrderService[Order Service]
        NotificationService[Notification Service]
    end

    subgraph "Data Layer"
        Repository[Repositories]
        Cache[Cache Manager]
        Queue[Queue Manager]
    end

    Router --> Auth
    Auth --> Validation
    Validation --> Controller
    Controller --> UserService
    Controller --> OrderService
    Controller --> NotificationService
    UserService --> Repository
    OrderService --> Repository
    NotificationService --> Queue
    Repository --> Cache
\`\`\`

## Data Flow

### User Registration Flow

\`\`\`mermaid
sequenceDiagram
    participant C as Client
    participant A as API
    participant V as Validator
    participant S as UserService
    participant D as Database
    participant E as EmailService

    C->>A: POST /users
    A->>V: Validate request
    V-->>A: Validation result
    A->>S: createUser(data)
    S->>D: Insert user
    D-->>S: User created
    S->>E: Send welcome email
    E-->>S: Email queued
    S-->>A: User object
    A-->>C: 201 Created
\`\`\`

## Data Model

### Entity Relationship Diagram

\`\`\`mermaid
erDiagram
    USER ||--o{ ORDER : places
    USER {
        uuid id PK
        string email UK
        string password_hash
        string name
        timestamp created_at
    }
    ORDER ||--|{ ORDER_ITEM : contains
    ORDER {
        uuid id PK
        uuid user_id FK
        decimal total
        string status
        timestamp created_at
    }
    ORDER_ITEM {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        int quantity
        decimal price
    }
    PRODUCT ||--o{ ORDER_ITEM : "ordered in"
    PRODUCT {
        uuid id PK
        string name
        decimal price
        int stock
    }
\`\`\`

## Technology Stack

| Layer | Technology | Purpose |
|-------|------------|---------|
| Frontend | React, TypeScript | User interface |
| API | Node.js, Express | REST API |
| Database | PostgreSQL | Primary data store |
| Cache | Redis | Session, cache |
| Queue | BullMQ | Background jobs |
| Search | Elasticsearch | Full-text search |

## Infrastructure

### Deployment Architecture

\`\`\`mermaid
graph TB
    subgraph "CDN"
        CF[CloudFront]
    end

    subgraph "Load Balancer"
        ALB[Application LB]
    end

    subgraph "Compute"
        ECS1[ECS Task 1]
        ECS2[ECS Task 2]
        ECS3[ECS Task 3]
    end

    subgraph "Data"
        RDS[(RDS PostgreSQL)]
        Redis[(ElastiCache)]
    end

    CF --> ALB
    ALB --> ECS1
    ALB --> ECS2
    ALB --> ECS3
    ECS1 --> RDS
    ECS2 --> RDS
    ECS3 --> RDS
    ECS1 --> Redis
    ECS2 --> Redis
    ECS3 --> Redis
\`\`\`

## Security

### Authentication Flow

\`\`\`mermaid
sequenceDiagram
    participant U as User
    participant F as Frontend
    participant A as API
    participant T as Token Service
    participant D as Database

    U->>F: Login request
    F->>A: POST /auth/login
    A->>D: Verify credentials
    D-->>A: User data
    A->>T: Generate tokens
    T-->>A: Access + Refresh tokens
    A-->>F: Tokens + User info
    F->>F: Store tokens
    F-->>U: Login success
\`\`\`

## Decision Log

See [Architecture Decision Records](./adr/) for detailed decisions.
```

## 출력 형식

```
📐 아키텍처 문서 생성 완료

생성된 문서:
- docs/architecture/README.md
- docs/architecture/system-context.md
- docs/architecture/data-model.md
- docs/architecture/deployment.md

다이어그램:
- C4 System Context
- C4 Container
- Component Diagram
- Sequence Diagrams (5개)
- ERD

기술 스택 문서화:
✅ Frontend: React, TypeScript
✅ Backend: Node.js, Express
✅ Database: PostgreSQL, Redis
✅ Infrastructure: AWS ECS
```

## 관련 명령어

- `/architecture-diagram` - 다이어그램 생성
- `/architecture-decision` - ADR 작성
- `/doc-api` - API 문서
