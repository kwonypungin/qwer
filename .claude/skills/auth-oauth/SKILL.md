---
name: auth-oauth
description: "OAuth 2.0 및 OIDC 인증 구현. Google, GitHub, Apple 소셜 로그인, 토큰 관리, 권한 스코프. Use for OAuth integration. Keywords: oauth, oauth2, oidc, social-login, google, github, apple, sso."
---

# OAuth 2.0 & OIDC Integration

OAuth 2.0 및 OpenID Connect 기반 인증을 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: oauth-designer
    trigger: OAuth 설계 시
    role: 인증 플로우 설계

  - name: provider-integrator
    trigger: 프로바이더 연동 시
    role: 소셜 로그인 구현

  - name: token-manager
    trigger: 토큰 관리 시
    role: 토큰 발급/갱신/폐기
```

## OAuth 2.0 설정

```typescript
// src/auth/oauth/config.ts
export interface OAuthProvider {
  name: string;
  clientId: string;
  clientSecret: string;
  authorizationUrl: string;
  tokenUrl: string;
  userInfoUrl: string;
  scopes: string[];
  redirectUri: string;
}

export const oauthProviders: Record<string, OAuthProvider> = {
  google: {
    name: 'Google',
    clientId: process.env.GOOGLE_CLIENT_ID!,
    clientSecret: process.env.GOOGLE_CLIENT_SECRET!,
    authorizationUrl: 'https://accounts.google.com/o/oauth2/v2/auth',
    tokenUrl: 'https://oauth2.googleapis.com/token',
    userInfoUrl: 'https://www.googleapis.com/oauth2/v2/userinfo',
    scopes: ['openid', 'email', 'profile'],
    redirectUri: `${process.env.APP_URL}/auth/callback/google`,
  },
  github: {
    name: 'GitHub',
    clientId: process.env.GITHUB_CLIENT_ID!,
    clientSecret: process.env.GITHUB_CLIENT_SECRET!,
    authorizationUrl: 'https://github.com/login/oauth/authorize',
    tokenUrl: 'https://github.com/login/oauth/access_token',
    userInfoUrl: 'https://api.github.com/user',
    scopes: ['user:email', 'read:user'],
    redirectUri: `${process.env.APP_URL}/auth/callback/github`,
  },
  apple: {
    name: 'Apple',
    clientId: process.env.APPLE_CLIENT_ID!,
    clientSecret: '', // Apple uses signed JWT
    authorizationUrl: 'https://appleid.apple.com/auth/authorize',
    tokenUrl: 'https://appleid.apple.com/auth/token',
    userInfoUrl: '', // Apple returns user info in ID token
    scopes: ['name', 'email'],
    redirectUri: `${process.env.APP_URL}/auth/callback/apple`,
  },
};
```

## OAuth 서비스

```typescript
// src/auth/oauth/service.ts
import { randomBytes, createHash } from 'crypto';
import jwt from 'jsonwebtoken';
import { oauthProviders, OAuthProvider } from './config';
import { redis } from '@/lib/redis';
import { prisma } from '@/lib/prisma';

interface TokenResponse {
  access_token: string;
  refresh_token?: string;
  id_token?: string;
  expires_in: number;
  token_type: string;
  scope?: string;
}

interface OAuthUser {
  id: string;
  email: string;
  name?: string;
  picture?: string;
  provider: string;
}

export class OAuthService {
  // PKCE 코드 생성
  generatePKCE(): { verifier: string; challenge: string } {
    const verifier = randomBytes(32).toString('base64url');
    const challenge = createHash('sha256')
      .update(verifier)
      .digest('base64url');
    return { verifier, challenge };
  }

  // State 토큰 생성 (CSRF 방지)
  async generateState(data?: Record<string, any>): Promise<string> {
    const state = randomBytes(32).toString('hex');
    await redis.setex(
      `oauth:state:${state}`,
      600, // 10분
      JSON.stringify(data || {})
    );
    return state;
  }

  // State 검증
  async verifyState(state: string): Promise<Record<string, any> | null> {
    const data = await redis.get(`oauth:state:${state}`);
    if (!data) return null;
    await redis.del(`oauth:state:${state}`);
    return JSON.parse(data);
  }

  // 인증 URL 생성
  async getAuthorizationUrl(
    providerName: string,
    options?: { state?: Record<string, any> }
  ): Promise<{ url: string; state: string; codeVerifier?: string }> {
    const provider = oauthProviders[providerName];
    if (!provider) throw new Error(`Unknown provider: ${providerName}`);

    const state = await this.generateState(options?.state);
    const pkce = this.generatePKCE();

    // PKCE verifier 저장
    await redis.setex(`oauth:pkce:${state}`, 600, pkce.verifier);

    const params = new URLSearchParams({
      client_id: provider.clientId,
      redirect_uri: provider.redirectUri,
      response_type: 'code',
      scope: provider.scopes.join(' '),
      state,
      code_challenge: pkce.challenge,
      code_challenge_method: 'S256',
    });

    // Google 특수 파라미터
    if (providerName === 'google') {
      params.set('access_type', 'offline');
      params.set('prompt', 'consent');
    }

    // Apple 특수 파라미터
    if (providerName === 'apple') {
      params.set('response_mode', 'form_post');
    }

    return {
      url: `${provider.authorizationUrl}?${params.toString()}`,
      state,
      codeVerifier: pkce.verifier,
    };
  }

  // 토큰 교환
  async exchangeCode(
    providerName: string,
    code: string,
    state: string
  ): Promise<TokenResponse> {
    const provider = oauthProviders[providerName];
    const codeVerifier = await redis.get(`oauth:pkce:${state}`);

    const params = new URLSearchParams({
      grant_type: 'authorization_code',
      client_id: provider.clientId,
      client_secret: provider.clientSecret,
      code,
      redirect_uri: provider.redirectUri,
    });

    if (codeVerifier) {
      params.set('code_verifier', codeVerifier);
    }

    const response = await fetch(provider.tokenUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        Accept: 'application/json',
      },
      body: params.toString(),
    });

    if (!response.ok) {
      throw new Error(`Token exchange failed: ${await response.text()}`);
    }

    return response.json();
  }

  // 사용자 정보 조회
  async getUserInfo(
    providerName: string,
    tokens: TokenResponse
  ): Promise<OAuthUser> {
    const provider = oauthProviders[providerName];

    // Apple은 ID 토큰에서 정보 추출
    if (providerName === 'apple' && tokens.id_token) {
      const decoded = jwt.decode(tokens.id_token) as any;
      return {
        id: decoded.sub,
        email: decoded.email,
        name: decoded.name,
        provider: 'apple',
      };
    }

    // 다른 프로바이더는 userinfo 엔드포인트 호출
    const response = await fetch(provider.userInfoUrl, {
      headers: {
        Authorization: `Bearer ${tokens.access_token}`,
        Accept: 'application/json',
      },
    });

    if (!response.ok) {
      throw new Error(`Failed to get user info: ${await response.text()}`);
    }

    const data = await response.json();

    // 프로바이더별 정규화
    switch (providerName) {
      case 'google':
        return {
          id: data.id,
          email: data.email,
          name: data.name,
          picture: data.picture,
          provider: 'google',
        };
      case 'github':
        return {
          id: String(data.id),
          email: data.email,
          name: data.name || data.login,
          picture: data.avatar_url,
          provider: 'github',
        };
      default:
        throw new Error(`Unknown provider: ${providerName}`);
    }
  }

  // 사용자 생성 또는 연결
  async findOrCreateUser(oauthUser: OAuthUser) {
    // 기존 OAuth 연결 확인
    const existingAccount = await prisma.oAuthAccount.findUnique({
      where: {
        provider_providerAccountId: {
          provider: oauthUser.provider,
          providerAccountId: oauthUser.id,
        },
      },
      include: { user: true },
    });

    if (existingAccount) {
      return existingAccount.user;
    }

    // 이메일로 기존 사용자 확인
    const existingUser = await prisma.user.findUnique({
      where: { email: oauthUser.email },
    });

    if (existingUser) {
      // OAuth 계정 연결
      await prisma.oAuthAccount.create({
        data: {
          userId: existingUser.id,
          provider: oauthUser.provider,
          providerAccountId: oauthUser.id,
        },
      });
      return existingUser;
    }

    // 새 사용자 생성
    return prisma.user.create({
      data: {
        email: oauthUser.email,
        name: oauthUser.name,
        avatar: oauthUser.picture,
        emailVerified: new Date(),
        oauthAccounts: {
          create: {
            provider: oauthUser.provider,
            providerAccountId: oauthUser.id,
          },
        },
      },
    });
  }
}

export const oauthService = new OAuthService();
```

## OAuth 라우트

```typescript
// src/routes/oauth.routes.ts
import { Router, Request, Response } from 'express';
import { oauthService } from '@/auth/oauth/service';
import { authService } from '@/auth/auth.service';

const router = Router();

// 인증 시작
router.get('/auth/:provider', async (req: Request, res: Response) => {
  try {
    const { provider } = req.params;
    const { redirect } = req.query;

    const { url, state } = await oauthService.getAuthorizationUrl(provider, {
      state: { redirect: redirect as string },
    });

    res.redirect(url);
  } catch (error) {
    res.status(400).json({ error: 'Failed to initiate OAuth' });
  }
});

// 콜백 처리
router.get('/auth/callback/:provider', async (req: Request, res: Response) => {
  try {
    const { provider } = req.params;
    const { code, state, error } = req.query;

    if (error) {
      return res.redirect(`/login?error=${error}`);
    }

    // State 검증
    const stateData = await oauthService.verifyState(state as string);
    if (!stateData) {
      return res.redirect('/login?error=invalid_state');
    }

    // 토큰 교환
    const tokens = await oauthService.exchangeCode(
      provider,
      code as string,
      state as string
    );

    // 사용자 정보 조회
    const oauthUser = await oauthService.getUserInfo(provider, tokens);

    // 사용자 생성/조회
    const user = await oauthService.findOrCreateUser(oauthUser);

    // 세션 토큰 발급
    const sessionToken = await authService.createSession(user.id);

    // 쿠키 설정 및 리다이렉트
    res.cookie('session', sessionToken, {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      maxAge: 7 * 24 * 60 * 60 * 1000, // 7일
    });

    const redirectUrl = stateData.redirect || '/dashboard';
    res.redirect(redirectUrl);
  } catch (error) {
    console.error('OAuth callback error:', error);
    res.redirect('/login?error=oauth_failed');
  }
});

// Apple POST 콜백 (form_post)
router.post('/auth/callback/apple', async (req: Request, res: Response) => {
  try {
    const { code, state, id_token, user } = req.body;

    // State 검증
    const stateData = await oauthService.verifyState(state);
    if (!stateData) {
      return res.redirect('/login?error=invalid_state');
    }

    // 토큰 교환
    const tokens = await oauthService.exchangeCode('apple', code, state);

    // Apple은 첫 로그인 시에만 user 정보 전달
    const userData = user ? JSON.parse(user) : null;
    const oauthUser = await oauthService.getUserInfo('apple', {
      ...tokens,
      id_token: id_token || tokens.id_token,
    });

    if (userData?.name) {
      oauthUser.name = `${userData.name.firstName} ${userData.name.lastName}`;
    }

    const dbUser = await oauthService.findOrCreateUser(oauthUser);
    const sessionToken = await authService.createSession(dbUser.id);

    res.cookie('session', sessionToken, {
      httpOnly: true,
      secure: true,
      sameSite: 'none',
      maxAge: 7 * 24 * 60 * 60 * 1000,
    });

    res.redirect(stateData.redirect || '/dashboard');
  } catch (error) {
    console.error('Apple OAuth error:', error);
    res.redirect('/login?error=apple_oauth_failed');
  }
});

// 계정 연결 해제
router.delete('/auth/connections/:provider', async (req: Request, res: Response) => {
  try {
    const { provider } = req.params;
    const userId = req.user!.id;

    // 최소 하나의 인증 방법은 남겨둠
    const accounts = await prisma.oAuthAccount.count({
      where: { userId },
    });
    const hasPassword = await prisma.user.findUnique({
      where: { id: userId },
      select: { passwordHash: true },
    });

    if (accounts <= 1 && !hasPassword?.passwordHash) {
      return res.status(400).json({
        error: 'Cannot disconnect last authentication method',
      });
    }

    await prisma.oAuthAccount.deleteMany({
      where: { userId, provider },
    });

    res.json({ message: 'Account disconnected' });
  } catch (error) {
    res.status(500).json({ error: 'Failed to disconnect account' });
  }
});

export { router as oauthRouter };
```

## React 클라이언트

```typescript
// src/hooks/use-oauth.ts
import { useCallback } from 'react';

const OAUTH_PROVIDERS = ['google', 'github', 'apple'] as const;
type OAuthProvider = typeof OAUTH_PROVIDERS[number];

export function useOAuth() {
  const login = useCallback((provider: OAuthProvider, redirect?: string) => {
    const url = new URL(`/api/auth/${provider}`, window.location.origin);
    if (redirect) {
      url.searchParams.set('redirect', redirect);
    }
    window.location.href = url.toString();
  }, []);

  const connectAccount = useCallback((provider: OAuthProvider) => {
    window.location.href = `/api/auth/${provider}?action=connect`;
  }, []);

  const disconnectAccount = useCallback(async (provider: OAuthProvider) => {
    const response = await fetch(`/api/auth/connections/${provider}`, {
      method: 'DELETE',
    });

    if (!response.ok) {
      const data = await response.json();
      throw new Error(data.error);
    }

    return true;
  }, []);

  return { login, connectAccount, disconnectAccount };
}

// src/components/OAuthButtons.tsx
import { useOAuth } from '@/hooks/use-oauth';
import { FcGoogle } from 'react-icons/fc';
import { FaGithub, FaApple } from 'react-icons/fa';

export function OAuthButtons({ redirect }: { redirect?: string }) {
  const { login } = useOAuth();

  return (
    <div className="space-y-3">
      <button
        onClick={() => login('google', redirect)}
        className="w-full flex items-center justify-center gap-3 px-4 py-2 border rounded-lg hover:bg-gray-50"
      >
        <FcGoogle size={20} />
        <span>Google로 계속하기</span>
      </button>

      <button
        onClick={() => login('github', redirect)}
        className="w-full flex items-center justify-center gap-3 px-4 py-2 bg-gray-900 text-white rounded-lg hover:bg-gray-800"
      >
        <FaGithub size={20} />
        <span>GitHub로 계속하기</span>
      </button>

      <button
        onClick={() => login('apple', redirect)}
        className="w-full flex items-center justify-center gap-3 px-4 py-2 bg-black text-white rounded-lg hover:bg-gray-900"
      >
        <FaApple size={20} />
        <span>Apple로 계속하기</span>
      </button>
    </div>
  );
}
```

## 출력 형식

```
🔐 OAuth 2.0 설정 완료

프로바이더:
├── Google (OIDC)
│   ├── 스코프: openid, email, profile
│   ├── PKCE: 지원
│   └── 상태: 활성
├── GitHub
│   ├── 스코프: user:email, read:user
│   ├── PKCE: 지원
│   └── 상태: 활성
└── Apple (Sign in with Apple)
    ├── 스코프: name, email
    ├── Response Mode: form_post
    └── 상태: 활성

보안 기능:
✅ PKCE (code_challenge)
✅ State 토큰 (CSRF 방지)
✅ Secure Cookie
✅ 토큰 암호화

기능:
├── 소셜 로그인
├── 계정 연결/해제
├── 자동 사용자 생성
└── 이메일 기반 계정 병합

엔드포인트:
GET  /auth/:provider          - 인증 시작
GET  /auth/callback/:provider - 콜백
POST /auth/callback/apple     - Apple 콜백
DELETE /auth/connections/:provider - 연결 해제
```

## 관련 명령어

- `/security-auth` - JWT 인증
- `/backend-api` - API 개발
- `/frontend-state` - 상태 관리
