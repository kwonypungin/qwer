---
name: architecture-diagram
description: "아키텍처 다이어그램 자동 생성. Mermaid, PlantUML, D2 형식 지원. 시스템, 컴포넌트, 시퀀스, ERD 다이어그램. Use for diagram generation, visualization. Keywords: diagram, mermaid, plantuml, d2, flowchart, sequence, erd, c4."
---

# Architecture Diagram

코드베이스 분석 기반 아키텍처 다이어그램을 자동 생성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: diagram-generator
    trigger: 다이어그램 생성 시
    role: Mermaid/PlantUML/D2 코드 생성

  - name: code-structure-analyzer
    trigger: 코드 구조 분석 시
    role: 클래스, 모듈, 의존성 추출
```

## 실행 컨텍스트

### 자동 로드 파일
- 프로젝트 소스 코드 구조
- `conductor/tech-stack.md` - 기술 스택

## 다이어그램 유형

### 1. C4 Model - System Context

```mermaid
C4Context
    title System Context Diagram

    Person(user, "User", "Application user")
    System(app, "Application", "Main application")
    System_Ext(payment, "Payment Gateway", "Handles payments")
    System_Ext(email, "Email Service", "Sends emails")

    Rel(user, app, "Uses")
    Rel(app, payment, "Processes payments")
    Rel(app, email, "Sends notifications")
```

### 2. C4 Model - Container

```mermaid
C4Container
    title Container Diagram

    Container(web, "Web App", "React", "User interface")
    Container(api, "API Server", "Node.js", "Business logic")
    Container(worker, "Worker", "Node.js", "Background jobs")
    ContainerDb(db, "Database", "PostgreSQL", "Stores data")
    ContainerDb(cache, "Cache", "Redis", "Session & cache")
    Container_Ext(queue, "Message Queue", "RabbitMQ")

    Rel(web, api, "HTTPS/JSON")
    Rel(api, db, "TCP/SQL")
    Rel(api, cache, "TCP")
    Rel(api, queue, "AMQP")
    Rel(worker, queue, "AMQP")
    Rel(worker, db, "TCP/SQL")
```

### 3. Component Diagram

```mermaid
flowchart TB
    subgraph Presentation
        UI[UI Components]
        Pages[Pages]
        Hooks[Custom Hooks]
    end

    subgraph Application
        Services[Services]
        UseCases[Use Cases]
    end

    subgraph Domain
        Entities[Entities]
        ValueObjects[Value Objects]
        DomainServices[Domain Services]
    end

    subgraph Infrastructure
        Repositories[Repositories]
        ApiClients[API Clients]
        Database[(Database)]
    end

    UI --> Hooks
    Pages --> Services
    Services --> UseCases
    UseCases --> Entities
    UseCases --> Repositories
    Repositories --> Database
```

### 4. Sequence Diagram

```mermaid
sequenceDiagram
    participant C as Client
    participant A as API Gateway
    participant U as User Service
    participant O as Order Service
    participant D as Database

    C->>A: POST /orders
    A->>A: Validate JWT
    A->>U: Get User Details
    U->>D: Query User
    D-->>U: User Data
    U-->>A: User Response
    A->>O: Create Order
    O->>D: Insert Order
    D-->>O: Order Created
    O-->>A: Order Response
    A-->>C: 201 Created
```

### 5. ERD (Entity Relationship)

```mermaid
erDiagram
    USER ||--o{ ORDER : places
    USER {
        uuid id PK
        string email UK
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
    ORDER_ITEM }|--|| PRODUCT : references
    ORDER_ITEM {
        uuid id PK
        uuid order_id FK
        uuid product_id FK
        int quantity
        decimal price
    }
    PRODUCT {
        uuid id PK
        string name
        decimal price
        int stock
    }
```

### 6. Class Diagram

```mermaid
classDiagram
    class User {
        +String id
        +String email
        +String name
        +createOrder() Order
        +updateProfile(data) void
    }

    class Order {
        +String id
        +String userId
        +List~OrderItem~ items
        +Decimal total
        +calculateTotal() Decimal
        +addItem(item) void
    }

    class OrderItem {
        +String productId
        +Int quantity
        +Decimal price
    }

    User "1" --> "*" Order : places
    Order "1" *-- "*" OrderItem : contains
```

### 7. State Diagram

```mermaid
stateDiagram-v2
    [*] --> Draft

    Draft --> Pending: Submit
    Pending --> Processing: Payment Received
    Processing --> Shipped: Ship Order
    Shipped --> Delivered: Confirm Delivery
    Delivered --> [*]

    Pending --> Cancelled: Cancel
    Processing --> Cancelled: Cancel
    Cancelled --> [*]

    Processing --> Refunded: Refund
    Shipped --> Refunded: Refund
    Refunded --> [*]
```

## D2 형식 지원

```d2
# d2/architecture.d2
direction: right

user: User {
  shape: person
}

app: Application {
  web: Web App
  api: API Server
  worker: Background Worker
}

infra: Infrastructure {
  db: PostgreSQL {
    shape: cylinder
  }
  cache: Redis {
    shape: cylinder
  }
  queue: RabbitMQ
}

user -> app.web: HTTPS
app.web -> app.api: REST
app.api -> infra.db
app.api -> infra.cache
app.api -> infra.queue
app.worker -> infra.queue
app.worker -> infra.db
```

## 출력 형식

```
📊 아키텍처 다이어그램 생성 완료

생성된 다이어그램:
- System Context (C4)
- Container Diagram (C4)
- Component Diagram
- Sequence Diagram (주요 플로우 3개)
- ERD
- Class Diagram

출력 파일:
- docs/diagrams/system-context.md
- docs/diagrams/container.md
- docs/diagrams/components.md
- docs/diagrams/sequences/
- docs/diagrams/erd.md
- docs/diagrams/classes.md

렌더링:
- Mermaid: GitHub/GitLab 자동 렌더링
- SVG: docs/images/*.svg
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/diagrams/*.md",
        "command": "npx mmdc -i docs/diagrams -o docs/images"
      }
    ]
  }
}
```

## 관련 명령어

- `/architecture-analyzer` - 아키텍처 분석
- `/doc-architecture` - 아키텍처 문서
- `/architecture-decision` - ADR 작성
