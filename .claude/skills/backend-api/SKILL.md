---
name: backend-api
description: "백엔드 API 개발. REST/GraphQL 엔드포인트, 미들웨어, 에러 처리, 검증. Use for API development. Keywords: api, rest, graphql, express, fastify, nest."
---

# Backend API Development

견고한 백엔드 API를 개발합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: endpoint-designer
    trigger: 엔드포인트 설계 시
    role: RESTful API 엔드포인트 설계

  - name: middleware-builder
    trigger: 미들웨어 생성 시
    role: 인증, 검증, 로깅 미들웨어 구현

  - name: error-handler
    trigger: 에러 처리 시
    role: 일관된 에러 응답 구현
```

## Express API 구조

```typescript
// src/app.ts
import express, { Express, Request, Response, NextFunction } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import compression from 'compression';
import { rateLimit } from 'express-rate-limit';
import { errorHandler } from './middleware/error-handler';
import { requestLogger } from './middleware/request-logger';
import { authenticate } from './middleware/authenticate';
import { routes } from './routes';

export function createApp(): Express {
  const app = express();

  // 보안 미들웨어
  app.use(helmet());
  app.use(cors({
    origin: process.env.CORS_ORIGIN?.split(',') || '*',
    credentials: true,
  }));

  // Rate limiting
  app.use(rateLimit({
    windowMs: 15 * 60 * 1000, // 15분
    max: 100, // 요청 제한
    standardHeaders: true,
    legacyHeaders: false,
  }));

  // 파싱 미들웨어
  app.use(express.json({ limit: '10mb' }));
  app.use(express.urlencoded({ extended: true }));
  app.use(compression());

  // 로깅
  app.use(requestLogger);

  // 헬스 체크
  app.get('/health', (req, res) => {
    res.json({ status: 'ok', timestamp: new Date().toISOString() });
  });

  // API 라우트
  app.use('/api', routes);

  // 404 처리
  app.use((req, res) => {
    res.status(404).json({
      error: {
        code: 'NOT_FOUND',
        message: `Route ${req.method} ${req.path} not found`,
      },
    });
  });

  // 에러 핸들러
  app.use(errorHandler);

  return app;
}
```

## 컨트롤러

```typescript
// src/controllers/users.controller.ts
import { Request, Response, NextFunction } from 'express';
import { z } from 'zod';
import { UserService } from '../services/user.service';
import { ApiResponse, ApiError } from '../utils/api-response';

// 요청 검증 스키마
const createUserSchema = z.object({
  email: z.string().email(),
  name: z.string().min(2).max(100),
  password: z.string().min(8),
});

const updateUserSchema = z.object({
  name: z.string().min(2).max(100).optional(),
  email: z.string().email().optional(),
});

export class UsersController {
  constructor(private userService: UserService) {}

  // GET /api/users
  list = async (req: Request, res: Response, next: NextFunction) => {
    try {
      const { page = 1, limit = 20, search } = req.query;

      const result = await this.userService.findAll({
        page: Number(page),
        limit: Math.min(Number(limit), 100),
        search: search as string,
      });

      return ApiResponse.paginated(res, result);
    } catch (error) {
      next(error);
    }
  };

  // GET /api/users/:id
  get = async (req: Request, res: Response, next: NextFunction) => {
    try {
      const user = await this.userService.findById(req.params.id);

      if (!user) {
        throw ApiError.notFound('User not found');
      }

      return ApiResponse.success(res, user);
    } catch (error) {
      next(error);
    }
  };

  // POST /api/users
  create = async (req: Request, res: Response, next: NextFunction) => {
    try {
      const data = createUserSchema.parse(req.body);
      const user = await this.userService.create(data);

      return ApiResponse.created(res, user);
    } catch (error) {
      next(error);
    }
  };

  // PATCH /api/users/:id
  update = async (req: Request, res: Response, next: NextFunction) => {
    try {
      const data = updateUserSchema.parse(req.body);
      const user = await this.userService.update(req.params.id, data);

      if (!user) {
        throw ApiError.notFound('User not found');
      }

      return ApiResponse.success(res, user);
    } catch (error) {
      next(error);
    }
  };

  // DELETE /api/users/:id
  delete = async (req: Request, res: Response, next: NextFunction) => {
    try {
      await this.userService.delete(req.params.id);
      return ApiResponse.noContent(res);
    } catch (error) {
      next(error);
    }
  };
}
```

## API 응답 유틸리티

```typescript
// src/utils/api-response.ts
import { Response } from 'express';

interface PaginatedResult<T> {
  data: T[];
  pagination: {
    page: number;
    limit: number;
    total: number;
    totalPages: number;
  };
}

export class ApiResponse {
  static success<T>(res: Response, data: T, statusCode = 200) {
    return res.status(statusCode).json({
      success: true,
      data,
    });
  }

  static created<T>(res: Response, data: T) {
    return this.success(res, data, 201);
  }

  static noContent(res: Response) {
    return res.status(204).send();
  }

  static paginated<T>(res: Response, result: PaginatedResult<T>) {
    return res.status(200).json({
      success: true,
      data: result.data,
      pagination: result.pagination,
    });
  }
}

export class ApiError extends Error {
  constructor(
    public statusCode: number,
    public code: string,
    message: string,
    public details?: any
  ) {
    super(message);
    this.name = 'ApiError';
  }

  static badRequest(message: string, details?: any) {
    return new ApiError(400, 'BAD_REQUEST', message, details);
  }

  static unauthorized(message = 'Unauthorized') {
    return new ApiError(401, 'UNAUTHORIZED', message);
  }

  static forbidden(message = 'Forbidden') {
    return new ApiError(403, 'FORBIDDEN', message);
  }

  static notFound(message = 'Not found') {
    return new ApiError(404, 'NOT_FOUND', message);
  }

  static conflict(message: string) {
    return new ApiError(409, 'CONFLICT', message);
  }

  static internal(message = 'Internal server error') {
    return new ApiError(500, 'INTERNAL_ERROR', message);
  }
}
```

## 미들웨어

```typescript
// src/middleware/error-handler.ts
import { Request, Response, NextFunction } from 'express';
import { ZodError } from 'zod';
import { ApiError } from '../utils/api-response';
import { logger } from '../utils/logger';

export function errorHandler(
  error: Error,
  req: Request,
  res: Response,
  next: NextFunction
) {
  // Zod 검증 에러
  if (error instanceof ZodError) {
    return res.status(400).json({
      success: false,
      error: {
        code: 'VALIDATION_ERROR',
        message: 'Validation failed',
        details: error.errors.map((e) => ({
          path: e.path.join('.'),
          message: e.message,
        })),
      },
    });
  }

  // API 에러
  if (error instanceof ApiError) {
    return res.status(error.statusCode).json({
      success: false,
      error: {
        code: error.code,
        message: error.message,
        details: error.details,
      },
    });
  }

  // 알 수 없는 에러
  logger.error('Unhandled error:', error);

  return res.status(500).json({
    success: false,
    error: {
      code: 'INTERNAL_ERROR',
      message: process.env.NODE_ENV === 'production'
        ? 'An unexpected error occurred'
        : error.message,
    },
  });
}

// src/middleware/authenticate.ts
import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';
import { ApiError } from '../utils/api-response';

export interface AuthRequest extends Request {
  user?: {
    id: string;
    email: string;
    role: string;
  };
}

export function authenticate(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  const authHeader = req.headers.authorization;

  if (!authHeader?.startsWith('Bearer ')) {
    throw ApiError.unauthorized('Missing or invalid authorization header');
  }

  const token = authHeader.split(' ')[1];

  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET!) as AuthRequest['user'];
    req.user = payload;
    next();
  } catch {
    throw ApiError.unauthorized('Invalid or expired token');
  }
}

// 권한 검사 미들웨어
export function authorize(...roles: string[]) {
  return (req: AuthRequest, res: Response, next: NextFunction) => {
    if (!req.user) {
      throw ApiError.unauthorized();
    }

    if (!roles.includes(req.user.role)) {
      throw ApiError.forbidden('Insufficient permissions');
    }

    next();
  };
}
```

## 라우터 정의

```typescript
// src/routes/index.ts
import { Router } from 'express';
import { UsersController } from '../controllers/users.controller';
import { UserService } from '../services/user.service';
import { authenticate, authorize } from '../middleware/authenticate';

const router = Router();
const userService = new UserService();
const usersController = new UsersController(userService);

// Public routes
router.post('/auth/login', authController.login);
router.post('/auth/register', authController.register);

// Protected routes
router.use(authenticate);

router.get('/users', usersController.list);
router.get('/users/:id', usersController.get);
router.patch('/users/:id', usersController.update);

// Admin only
router.post('/users', authorize('admin'), usersController.create);
router.delete('/users/:id', authorize('admin'), usersController.delete);

export { router as routes };
```

## 출력 형식

```
🚀 API 구조 생성 완료

프레임워크: Express + TypeScript

엔드포인트:
├── POST   /api/auth/login
├── POST   /api/auth/register
├── GET    /api/users
├── GET    /api/users/:id
├── POST   /api/users (Admin)
├── PATCH  /api/users/:id
└── DELETE /api/users/:id (Admin)

미들웨어:
✅ CORS
✅ Helmet (보안)
✅ Rate Limiting
✅ Request Logger
✅ Authentication (JWT)
✅ Authorization (RBAC)
✅ Error Handler

검증: Zod

응답 형식:
{
  "success": true,
  "data": { ... },
  "pagination": { ... }
}

에러 형식:
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "...",
    "details": [...]
  }
}
```

## 관련 명령어

- `/api-designer` - API 설계
- `/doc-api` - API 문서
- `/security-auth` - 인증 구현
