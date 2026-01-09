---
name: devops-docker
description: "Docker 컨테이너화. Dockerfile 작성, docker-compose 구성, 멀티스테이지 빌드, 최적화. Use for containerization, Docker setup. Keywords: docker, dockerfile, compose, container, image, multi-stage."
---

# Docker Configuration

Docker를 이용한 컨테이너화 및 개발 환경 구성을 지원합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: dockerfile-generator
    trigger: Dockerfile 생성 시
    role: 최적화된 Dockerfile 생성

  - name: compose-builder
    trigger: docker-compose 구성 시
    role: 개발/프로덕션 compose 파일 생성

  - name: image-optimizer
    trigger: 이미지 최적화 시
    role: 이미지 크기 및 빌드 시간 최적화
```

## Dockerfile (Node.js)

### 멀티스테이지 빌드

```dockerfile
# Dockerfile
# Stage 1: Dependencies
FROM node:20-alpine AS deps
RUN apk add --no-cache libc6-compat
WORKDIR /app

# Install pnpm
RUN corepack enable && corepack prepare pnpm@latest --activate

# Copy package files
COPY package.json pnpm-lock.yaml ./

# Install dependencies
RUN pnpm install --frozen-lockfile

# Stage 2: Builder
FROM node:20-alpine AS builder
WORKDIR /app

RUN corepack enable && corepack prepare pnpm@latest --activate

COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Build
ENV NODE_ENV=production
RUN pnpm build

# Prune dev dependencies
RUN pnpm prune --prod

# Stage 3: Runner
FROM node:20-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV PORT=3000

# Security: Run as non-root user
RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 appuser

# Copy built assets
COPY --from=builder --chown=appuser:nodejs /app/dist ./dist
COPY --from=builder --chown=appuser:nodejs /app/node_modules ./node_modules
COPY --from=builder --chown=appuser:nodejs /app/package.json ./

USER appuser

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:3000/health || exit 1

CMD ["node", "dist/main.js"]
```

### Next.js 최적화 Dockerfile

```dockerfile
# Dockerfile.nextjs
FROM node:20-alpine AS base

# Stage 1: Dependencies
FROM base AS deps
RUN apk add --no-cache libc6-compat
WORKDIR /app

COPY package.json pnpm-lock.yaml ./
RUN corepack enable pnpm && pnpm install --frozen-lockfile

# Stage 2: Builder
FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .

ENV NEXT_TELEMETRY_DISABLED 1

RUN corepack enable pnpm && pnpm build

# Stage 3: Runner
FROM base AS runner
WORKDIR /app

ENV NODE_ENV production
ENV NEXT_TELEMETRY_DISABLED 1

RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

COPY --from=builder /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

USER nextjs

EXPOSE 3000

ENV PORT 3000
ENV HOSTNAME "0.0.0.0"

CMD ["node", "server.js"]
```

## Docker Compose

### 개발 환경

```yaml
# docker-compose.yml
version: '3.9'

services:
  app:
    build:
      context: .
      dockerfile: Dockerfile
      target: deps  # 개발 시 deps 스테이지만
    volumes:
      - .:/app
      - /app/node_modules
    ports:
      - "3000:3000"
    environment:
      - NODE_ENV=development
      - DATABASE_URL=postgresql://postgres:postgres@db:5432/app
      - REDIS_URL=redis://redis:6379
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started
    command: pnpm dev

  db:
    image: postgres:15-alpine
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./scripts/init-db.sql:/docker-entrypoint-initdb.d/init.sql
    environment:
      POSTGRES_USER: postgres
      POSTGRES_PASSWORD: postgres
      POSTGRES_DB: app
    ports:
      - "5432:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 5s
      timeout: 5s
      retries: 5

  redis:
    image: redis:7-alpine
    volumes:
      - redis_data:/data
    ports:
      - "6379:6379"
    command: redis-server --appendonly yes

  mailhog:
    image: mailhog/mailhog
    ports:
      - "1025:1025"
      - "8025:8025"

volumes:
  postgres_data:
  redis_data:
```

### 프로덕션 환경

```yaml
# docker-compose.prod.yml
version: '3.9'

services:
  app:
    image: ${REGISTRY}/app:${VERSION:-latest}
    deploy:
      replicas: 3
      resources:
        limits:
          cpus: '1'
          memory: 512M
        reservations:
          cpus: '0.5'
          memory: 256M
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
    environment:
      - NODE_ENV=production
      - DATABASE_URL=${DATABASE_URL}
      - REDIS_URL=${REDIS_URL}
    healthcheck:
      test: ["CMD", "wget", "--spider", "-q", "http://localhost:3000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
    logging:
      driver: json-file
      options:
        max-size: "10m"
        max-file: "3"

  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf:ro
      - ./certs:/etc/nginx/certs:ro
    depends_on:
      - app
```

## .dockerignore

```
# .dockerignore
node_modules
npm-debug.log
.git
.gitignore
.env*
!.env.example
Dockerfile*
docker-compose*
.dockerignore
README.md
.vscode
.idea
coverage
.next
dist
*.log
```

## 이미지 최적화 팁

```yaml
optimization:
  multistage:
    description: "멀티스테이지 빌드로 최종 이미지 크기 최소화"
    before: "1.2GB"
    after: "180MB"

  alpineBase:
    description: "Alpine 기반 이미지 사용"
    benefit: "더 작은 베이스 이미지"

  layerCache:
    description: "변경 빈도 낮은 레이어를 먼저 배치"
    example: |
      COPY package.json pnpm-lock.yaml ./  # 먼저
      RUN pnpm install
      COPY . .  # 나중에

  pruneDevDeps:
    description: "프로덕션 빌드 후 devDependencies 제거"
    command: "pnpm prune --prod"
```

## 출력 형식

```
🐳 Docker 구성 완료

생성된 파일:
- Dockerfile (멀티스테이지)
- docker-compose.yml (개발)
- docker-compose.prod.yml (프로덕션)
- .dockerignore

이미지 정보:
- Base: node:20-alpine
- 예상 크기: ~180MB
- 스테이지: deps → builder → runner

서비스:
- app: Node.js 애플리케이션
- db: PostgreSQL 15
- redis: Redis 7
- mailhog: 이메일 테스트 (개발)

명령어:
# 개발 환경 시작
docker-compose up -d

# 프로덕션 빌드
docker build -t myapp:latest .

# 이미지 크기 확인
docker images myapp
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/Dockerfile*",
        "command": "docker build --check . || true"
      }
    ]
  }
}
```

## 관련 명령어

- `/devops-k8s` - Kubernetes 배포
- `/devops-ci` - CI 파이프라인
- `/devops-monitoring` - 모니터링
