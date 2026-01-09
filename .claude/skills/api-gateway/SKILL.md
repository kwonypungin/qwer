---
name: api-gateway
description: "API Gateway 설정 및 구성. Kong, AWS API Gateway, Nginx 설정, Rate Limiting, Authentication, CORS. Use for gateway config, rate limiting, auth. Keywords: gateway, kong, nginx, rate-limit, cors, proxy, loadbalancer."
---

# API Gateway

API Gateway 설정 및 마이크로서비스 라우팅을 구성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: gateway-config-generator
    trigger: Gateway 설정 생성 시
    role: Kong/Nginx/AWS Gateway 설정 자동 생성

  - name: security-policy-analyzer
    trigger: 보안 정책 검토 시
    role: Rate limiting, Auth, CORS 정책 검증
```

## 실행 컨텍스트

### 자동 로드 파일
- `conductor/tech-stack.md` - 인프라 스택
- `openapi.yaml` - API 엔드포인트 목록

## Gateway 유형별 설정

### 1. Kong Gateway

```yaml
# kong.yaml
_format_version: "3.0"
_transform: true

services:
  - name: user-service
    url: http://user-service:3000
    routes:
      - name: user-routes
        paths:
          - /api/users
        strip_path: false
    plugins:
      - name: rate-limiting
        config:
          minute: 100
          policy: local
      - name: jwt
        config:
          secret_is_base64: false
      - name: cors
        config:
          origins:
            - https://example.com
          methods:
            - GET
            - POST
            - PUT
            - DELETE
          headers:
            - Authorization
            - Content-Type
          credentials: true

  - name: order-service
    url: http://order-service:3001
    routes:
      - name: order-routes
        paths:
          - /api/orders
```

### 2. Nginx Reverse Proxy

```nginx
# nginx.conf
upstream user_service {
    server user-service:3000;
    keepalive 32;
}

upstream order_service {
    server order-service:3001;
    keepalive 32;
}

server {
    listen 80;
    server_name api.example.com;

    # Rate Limiting
    limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;

    # CORS Headers
    add_header 'Access-Control-Allow-Origin' '$http_origin' always;
    add_header 'Access-Control-Allow-Methods' 'GET, POST, PUT, DELETE, OPTIONS' always;
    add_header 'Access-Control-Allow-Headers' 'Authorization, Content-Type' always;

    location /api/users {
        limit_req zone=api_limit burst=20 nodelay;
        proxy_pass http://user_service;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }

    location /api/orders {
        limit_req zone=api_limit burst=20 nodelay;
        proxy_pass http://order_service;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
    }
}
```

### 3. AWS API Gateway (Serverless)

```yaml
# serverless.yml
service: api-gateway

provider:
  name: aws
  runtime: nodejs20.x

functions:
  users:
    handler: src/handlers/users.handler
    events:
      - http:
          path: /users
          method: get
          cors: true
          authorizer:
            name: jwtAuthorizer
            type: COGNITO_USER_POOLS
            arn: ${self:custom.cognitoArn}
      - http:
          path: /users
          method: post
          cors: true

custom:
  cognitoArn: arn:aws:cognito-idp:...
```

### 4. Express.js Gateway (Node.js)

```typescript
// gateway/index.ts
import express from 'express';
import { createProxyMiddleware } from 'http-proxy-middleware';
import rateLimit from 'express-rate-limit';
import cors from 'cors';
import { authenticateJWT } from './middleware/auth';

const app = express();

// CORS
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS?.split(','),
  credentials: true,
}));

// Rate Limiting
const limiter = rateLimit({
  windowMs: 60 * 1000,
  max: 100,
  standardHeaders: true,
  legacyHeaders: false,
});
app.use(limiter);

// Authentication
app.use('/api', authenticateJWT);

// Service Proxies
app.use('/api/users', createProxyMiddleware({
  target: 'http://user-service:3000',
  changeOrigin: true,
  pathRewrite: { '^/api/users': '/users' },
}));

app.use('/api/orders', createProxyMiddleware({
  target: 'http://order-service:3001',
  changeOrigin: true,
}));

app.listen(8080);
```

## 보안 정책

```yaml
security:
  authentication:
    - type: jwt
      config:
        algorithm: RS256
        issuer: https://auth.example.com
    - type: api_key
      config:
        header: X-API-Key

  rateLimit:
    default: 100/minute
    authenticated: 1000/minute
    premium: 10000/minute

  cors:
    allowedOrigins:
      - https://app.example.com
      - https://admin.example.com
    allowedMethods:
      - GET
      - POST
      - PUT
      - DELETE
    allowCredentials: true
```

## 출력 형식

```
🚪 API Gateway 설정 완료

Gateway: Kong 3.0
서비스: 4개

라우팅:
- /api/users → user-service:3000
- /api/orders → order-service:3001
- /api/products → product-service:3002
- /api/auth → auth-service:3003

보안 정책:
✅ JWT 인증 활성화
✅ Rate Limiting: 100 req/min
✅ CORS: 2개 origin 허용

생성된 파일:
- kong.yaml (Kong 설정)
- docker-compose.gateway.yml
- docs/gateway-architecture.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/kong.yaml",
        "command": "deck validate kong.yaml"
      }
    ]
  }
}
```

## 관련 명령어

- `/devops-docker` - Docker 구성
- `/security-auth` - 인증 설정
- `/devops-monitoring` - 모니터링 설정
