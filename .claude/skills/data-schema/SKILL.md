---
name: data-schema
description: "데이터베이스 스키마 설계. ERD 생성, 정규화, 인덱싱 전략, 관계 모델링. Use for schema design, database modeling. Keywords: schema, erd, database, modeling, normalization, index."
---

# Database Schema Design

효율적인 데이터베이스 스키마를 설계합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: erd-designer
    trigger: ERD 설계 시
    role: 엔티티-관계 다이어그램 설계

  - name: normalizer
    trigger: 정규화 시
    role: 데이터 정규화 분석

  - name: index-advisor
    trigger: 인덱스 설계 시
    role: 인덱싱 전략 제안
```

## Prisma 스키마

```prisma
// prisma/schema.prisma
generator client {
  provider        = "prisma-client-js"
  previewFeatures = ["fullTextSearch"]
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

// === 사용자 도메인 ===
model User {
  id            String    @id @default(cuid())
  email         String    @unique
  emailVerified DateTime?
  passwordHash  String?
  name          String
  avatar        String?

  // 관계
  accounts      Account[]
  sessions      Session[]
  orders        Order[]
  reviews       Review[]
  addresses     Address[]
  cart          Cart?

  // 타임스탬프
  createdAt     DateTime  @default(now())
  updatedAt     DateTime  @updatedAt
  deletedAt     DateTime? // Soft delete

  @@index([email])
  @@index([createdAt])
  @@map("users")
}

model Account {
  id                String  @id @default(cuid())
  userId            String
  type              String
  provider          String
  providerAccountId String
  refresh_token     String? @db.Text
  access_token      String? @db.Text
  expires_at        Int?
  token_type        String?
  scope             String?
  id_token          String? @db.Text

  user User @relation(fields: [userId], references: [id], onDelete: Cascade)

  @@unique([provider, providerAccountId])
  @@index([userId])
  @@map("accounts")
}

// === 상품 도메인 ===
model Product {
  id          String   @id @default(cuid())
  name        String
  slug        String   @unique
  description String?  @db.Text
  price       Decimal  @db.Decimal(10, 2)
  comparePrice Decimal? @db.Decimal(10, 2)
  sku         String   @unique
  stock       Int      @default(0)
  status      ProductStatus @default(DRAFT)

  // 관계
  categoryId  String
  category    Category @relation(fields: [categoryId], references: [id])
  images      ProductImage[]
  variants    ProductVariant[]
  orderItems  OrderItem[]
  reviews     Review[]
  cartItems   CartItem[]

  // 메타데이터
  metadata    Json?

  createdAt   DateTime @default(now())
  updatedAt   DateTime @updatedAt

  @@index([slug])
  @@index([categoryId])
  @@index([status])
  @@index([price])
  @@fulltext([name, description])
  @@map("products")
}

model ProductVariant {
  id        String  @id @default(cuid())
  productId String
  product   Product @relation(fields: [productId], references: [id], onDelete: Cascade)
  name      String
  sku       String  @unique
  price     Decimal @db.Decimal(10, 2)
  stock     Int     @default(0)
  options   Json    // { "color": "red", "size": "M" }

  orderItems OrderItem[]
  cartItems  CartItem[]

  @@index([productId])
  @@map("product_variants")
}

model Category {
  id       String     @id @default(cuid())
  name     String
  slug     String     @unique
  parentId String?
  parent   Category?  @relation("CategoryTree", fields: [parentId], references: [id])
  children Category[] @relation("CategoryTree")
  products Product[]

  @@index([parentId])
  @@map("categories")
}

// === 주문 도메인 ===
model Order {
  id            String      @id @default(cuid())
  orderNumber   String      @unique
  userId        String
  user          User        @relation(fields: [userId], references: [id])

  // 금액
  subtotal      Decimal     @db.Decimal(10, 2)
  tax           Decimal     @db.Decimal(10, 2)
  shipping      Decimal     @db.Decimal(10, 2)
  discount      Decimal     @db.Decimal(10, 2) @default(0)
  total         Decimal     @db.Decimal(10, 2)

  // 상태
  status        OrderStatus @default(PENDING)
  paymentStatus PaymentStatus @default(PENDING)

  // 관계
  items         OrderItem[]
  payments      Payment[]
  shippingAddress Address? @relation(fields: [shippingAddressId], references: [id])
  shippingAddressId String?

  // 타임스탬프
  paidAt        DateTime?
  shippedAt     DateTime?
  deliveredAt   DateTime?
  cancelledAt   DateTime?
  createdAt     DateTime    @default(now())
  updatedAt     DateTime    @updatedAt

  @@index([userId])
  @@index([status])
  @@index([createdAt])
  @@index([orderNumber])
  @@map("orders")
}

model OrderItem {
  id          String   @id @default(cuid())
  orderId     String
  order       Order    @relation(fields: [orderId], references: [id], onDelete: Cascade)
  productId   String
  product     Product  @relation(fields: [productId], references: [id])
  variantId   String?
  variant     ProductVariant? @relation(fields: [variantId], references: [id])

  quantity    Int
  unitPrice   Decimal  @db.Decimal(10, 2)
  total       Decimal  @db.Decimal(10, 2)

  @@index([orderId])
  @@index([productId])
  @@map("order_items")
}

// === Enums ===
enum ProductStatus {
  DRAFT
  ACTIVE
  ARCHIVED
}

enum OrderStatus {
  PENDING
  CONFIRMED
  PROCESSING
  SHIPPED
  DELIVERED
  CANCELLED
  REFUNDED
}

enum PaymentStatus {
  PENDING
  PAID
  FAILED
  REFUNDED
}
```

## ERD 다이어그램

```mermaid
erDiagram
    USER ||--o{ ORDER : places
    USER ||--o{ REVIEW : writes
    USER ||--o{ ADDRESS : has
    USER ||--o| CART : has

    ORDER ||--|{ ORDER_ITEM : contains
    ORDER }o--|| ADDRESS : ships_to
    ORDER ||--o{ PAYMENT : has

    PRODUCT ||--|{ ORDER_ITEM : ordered_in
    PRODUCT ||--o{ PRODUCT_VARIANT : has
    PRODUCT ||--o{ REVIEW : has
    PRODUCT }o--|| CATEGORY : belongs_to
    PRODUCT ||--o{ PRODUCT_IMAGE : has

    CATEGORY ||--o{ CATEGORY : parent_of

    CART ||--|{ CART_ITEM : contains
    CART_ITEM }o--|| PRODUCT : references
```

## 인덱싱 전략

```sql
-- 복합 인덱스 (자주 함께 조회되는 컬럼)
CREATE INDEX idx_orders_user_status ON orders(user_id, status);
CREATE INDEX idx_orders_created_status ON orders(created_at DESC, status);

-- 부분 인덱스 (특정 조건의 데이터만)
CREATE INDEX idx_products_active ON products(id)
WHERE status = 'ACTIVE';

-- 커버링 인덱스 (쿼리에 필요한 모든 컬럼 포함)
CREATE INDEX idx_products_listing ON products(category_id, status, price)
INCLUDE (name, slug, stock);

-- GIN 인덱스 (전문 검색, JSON)
CREATE INDEX idx_products_search ON products
USING GIN(to_tsvector('korean', name || ' ' || COALESCE(description, '')));

CREATE INDEX idx_product_variants_options ON product_variants
USING GIN(options);
```

## 출력 형식

```
📐 스키마 설계 완료

도메인:
- User (사용자)
- Product (상품)
- Order (주문)
- Payment (결제)

테이블: 15개
관계: 20개

정규화:
✅ 1NF: 원자값
✅ 2NF: 부분 함수 종속 제거
✅ 3NF: 이행적 함수 종속 제거

인덱스 전략:
- Primary Keys: 15개
- Foreign Keys: 12개
- 복합 인덱스: 5개
- 부분 인덱스: 2개
- 전문 검색 인덱스: 1개

생성된 파일:
- prisma/schema.prisma
- docs/erd.md (Mermaid 다이어그램)
- scripts/indexes.sql
```

## 관련 명령어

- `/data-migration` - 마이그레이션
- `/data-validation` - 데이터 검증
- `/architecture-diagram` - 다이어그램 생성
