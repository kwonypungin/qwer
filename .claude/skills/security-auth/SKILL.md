---
name: security-auth
description: "인증/인가 시스템 구현. JWT, OAuth2, OIDC, Session 기반 인증. RBAC, ABAC 권한 관리. Use for authentication, authorization. Keywords: auth, jwt, oauth, session, rbac, authentication, authorization."
---

# Authentication & Authorization

안전한 인증 및 인가 시스템을 설계하고 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: auth-designer
    trigger: 인증 설계 시
    role: 인증 아키텍처 설계

  - name: token-manager
    trigger: 토큰 관리 시
    role: JWT/세션 토큰 관리 로직 생성

  - name: permission-builder
    trigger: 권한 설계 시
    role: RBAC/ABAC 권한 모델 구축
```

## JWT 인증

```typescript
// auth/jwt.ts
import jwt from 'jsonwebtoken';
import { Redis } from 'ioredis';

interface TokenPayload {
  userId: string;
  email: string;
  roles: string[];
  permissions: string[];
}

interface TokenPair {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
}

class JWTAuthService {
  private readonly accessSecret: string;
  private readonly refreshSecret: string;
  private readonly accessExpiry = '15m';
  private readonly refreshExpiry = '7d';
  private redis: Redis;

  constructor(redis: Redis) {
    this.accessSecret = process.env.JWT_ACCESS_SECRET!;
    this.refreshSecret = process.env.JWT_REFRESH_SECRET!;
    this.redis = redis;
  }

  generateTokens(payload: TokenPayload): TokenPair {
    const accessToken = jwt.sign(payload, this.accessSecret, {
      expiresIn: this.accessExpiry,
      algorithm: 'RS256',
      issuer: 'my-app',
      audience: 'my-app-users',
    });

    const refreshToken = jwt.sign(
      { userId: payload.userId, tokenId: crypto.randomUUID() },
      this.refreshSecret,
      {
        expiresIn: this.refreshExpiry,
        algorithm: 'RS256',
      }
    );

    return {
      accessToken,
      refreshToken,
      expiresIn: 900, // 15 minutes in seconds
    };
  }

  async verifyAccessToken(token: string): Promise<TokenPayload> {
    // 블랙리스트 확인
    const isBlacklisted = await this.redis.get(`blacklist:${token}`);
    if (isBlacklisted) {
      throw new Error('Token has been revoked');
    }

    return jwt.verify(token, this.accessSecret, {
      algorithms: ['RS256'],
      issuer: 'my-app',
      audience: 'my-app-users',
    }) as TokenPayload;
  }

  async revokeToken(token: string): Promise<void> {
    const decoded = jwt.decode(token) as { exp: number };
    const ttl = decoded.exp - Math.floor(Date.now() / 1000);

    if (ttl > 0) {
      await this.redis.setex(`blacklist:${token}`, ttl, '1');
    }
  }

  async refreshTokens(refreshToken: string): Promise<TokenPair> {
    const payload = jwt.verify(refreshToken, this.refreshSecret) as {
      userId: string;
      tokenId: string;
    };

    // 리프레시 토큰 재사용 감지
    const isUsed = await this.redis.get(`refresh:${payload.tokenId}`);
    if (isUsed) {
      // 토큰 재사용 감지 - 모든 세션 무효화
      await this.revokeAllUserTokens(payload.userId);
      throw new Error('Token reuse detected');
    }

    // 사용된 토큰으로 표시
    await this.redis.setex(`refresh:${payload.tokenId}`, 60 * 60 * 24 * 7, '1');

    // 사용자 정보 조회 후 새 토큰 발급
    const user = await this.getUserById(payload.userId);
    return this.generateTokens({
      userId: user.id,
      email: user.email,
      roles: user.roles,
      permissions: user.permissions,
    });
  }

  private async revokeAllUserTokens(userId: string): Promise<void> {
    await this.redis.incr(`user:${userId}:tokenVersion`);
  }

  private async getUserById(userId: string): Promise<any> {
    // 데이터베이스에서 사용자 조회
  }
}
```

## OAuth2 / OIDC

```typescript
// auth/oauth.ts
import { OAuth2Client } from 'google-auth-library';

class OAuthService {
  private googleClient: OAuth2Client;

  constructor() {
    this.googleClient = new OAuth2Client({
      clientId: process.env.GOOGLE_CLIENT_ID,
      clientSecret: process.env.GOOGLE_CLIENT_SECRET,
      redirectUri: process.env.GOOGLE_REDIRECT_URI,
    });
  }

  getGoogleAuthUrl(): string {
    return this.googleClient.generateAuthUrl({
      access_type: 'offline',
      scope: [
        'https://www.googleapis.com/auth/userinfo.email',
        'https://www.googleapis.com/auth/userinfo.profile',
      ],
      prompt: 'consent',
    });
  }

  async verifyGoogleToken(code: string): Promise<GoogleUser> {
    const { tokens } = await this.googleClient.getToken(code);
    this.googleClient.setCredentials(tokens);

    const ticket = await this.googleClient.verifyIdToken({
      idToken: tokens.id_token!,
      audience: process.env.GOOGLE_CLIENT_ID,
    });

    const payload = ticket.getPayload()!;
    return {
      googleId: payload.sub,
      email: payload.email!,
      name: payload.name!,
      picture: payload.picture,
      emailVerified: payload.email_verified,
    };
  }
}
```

## RBAC 권한 관리

```typescript
// auth/rbac.ts
type Permission = string;
type Role = string;

interface RoleDefinition {
  name: Role;
  permissions: Permission[];
  inherits?: Role[];
}

const roles: Record<Role, RoleDefinition> = {
  guest: {
    name: 'guest',
    permissions: ['read:public'],
  },
  user: {
    name: 'user',
    permissions: ['read:own', 'write:own', 'delete:own'],
    inherits: ['guest'],
  },
  moderator: {
    name: 'moderator',
    permissions: ['read:all', 'write:all', 'moderate:content'],
    inherits: ['user'],
  },
  admin: {
    name: 'admin',
    permissions: ['*'],
    inherits: ['moderator'],
  },
};

class RBACService {
  private rolePermissions: Map<Role, Set<Permission>> = new Map();

  constructor() {
    this.buildPermissionCache();
  }

  private buildPermissionCache(): void {
    const getPermissions = (role: Role): Set<Permission> => {
      if (this.rolePermissions.has(role)) {
        return this.rolePermissions.get(role)!;
      }

      const roleDef = roles[role];
      const perms = new Set(roleDef.permissions);

      if (roleDef.inherits) {
        for (const inheritedRole of roleDef.inherits) {
          const inheritedPerms = getPermissions(inheritedRole);
          inheritedPerms.forEach((p) => perms.add(p));
        }
      }

      this.rolePermissions.set(role, perms);
      return perms;
    };

    Object.keys(roles).forEach(getPermissions);
  }

  hasPermission(userRoles: Role[], permission: Permission): boolean {
    for (const role of userRoles) {
      const perms = this.rolePermissions.get(role);
      if (perms?.has('*') || perms?.has(permission)) {
        return true;
      }
    }
    return false;
  }

  hasAnyPermission(userRoles: Role[], permissions: Permission[]): boolean {
    return permissions.some((p) => this.hasPermission(userRoles, p));
  }

  hasAllPermissions(userRoles: Role[], permissions: Permission[]): boolean {
    return permissions.every((p) => this.hasPermission(userRoles, p));
  }
}

// Express 미들웨어
export function requirePermission(...permissions: Permission[]) {
  return (req: Request, res: Response, next: NextFunction) => {
    const rbac = new RBACService();
    const userRoles = req.user?.roles || [];

    if (!rbac.hasAllPermissions(userRoles, permissions)) {
      return res.status(403).json({
        error: 'Forbidden',
        message: 'Insufficient permissions',
      });
    }

    next();
  };
}
```

## 출력 형식

```
🔐 인증/인가 시스템 생성 완료

인증 방식: JWT + OAuth2 (Google, GitHub)

생성된 파일:
- auth/jwt.ts (JWT 토큰 관리)
- auth/oauth.ts (OAuth2 연동)
- auth/rbac.ts (RBAC 권한 관리)
- middleware/auth.ts (인증 미들웨어)

토큰 설정:
- Access Token: 15분
- Refresh Token: 7일
- 알고리즘: RS256

권한 모델:
- guest: read:public
- user: read:own, write:own, delete:own
- moderator: read:all, write:all, moderate:content
- admin: * (전체 권한)

보안 기능:
✅ 토큰 블랙리스트 (Redis)
✅ 리프레시 토큰 로테이션
✅ 토큰 재사용 감지
✅ CSRF 보호
```

## 관련 명령어

- `/security-rbac` - RBAC 상세 설정
- `/security-oauth` - OAuth 제공자 연동
- `/security-session` - 세션 관리
