---
name: perf-optimization
description: "성능 최적화 가이드. 웹 성능, Core Web Vitals, 이미지 최적화, 번들 최적화. Use for performance optimization. Keywords: performance, lighthouse, web-vitals, optimization, speed."
---

# Performance Optimization

웹 애플리케이션 성능을 최적화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: perf-auditor
    trigger: 성능 감사 시
    role: Core Web Vitals 분석

  - name: bundle-optimizer
    trigger: 번들 최적화 시
    role: 번들 크기 및 로딩 최적화

  - name: image-optimizer
    trigger: 이미지 최적화 시
    role: 이미지 포맷 및 로딩 전략
```

## Core Web Vitals 최적화

```typescript
// src/utils/web-vitals.ts
import { onCLS, onINP, onLCP, onFCP, onTTFB, type Metric } from 'web-vitals';

interface VitalsReport {
  name: string;
  value: number;
  rating: 'good' | 'needs-improvement' | 'poor';
  delta: number;
  id: string;
}

export function initWebVitals(onReport: (report: VitalsReport) => void) {
  const reportHandler = (metric: Metric) => {
    onReport({
      name: metric.name,
      value: metric.value,
      rating: metric.rating,
      delta: metric.delta,
      id: metric.id,
    });
  };

  onCLS(reportHandler);   // Cumulative Layout Shift
  onINP(reportHandler);   // Interaction to Next Paint
  onLCP(reportHandler);   // Largest Contentful Paint
  onFCP(reportHandler);   // First Contentful Paint
  onTTFB(reportHandler);  // Time to First Byte
}

// 분석용 전송
export function sendToAnalytics(metric: VitalsReport) {
  const body = JSON.stringify({
    name: metric.name,
    value: metric.value,
    rating: metric.rating,
    url: window.location.href,
    timestamp: Date.now(),
  });

  // Beacon API로 전송 (페이지 이탈 시에도 전송 보장)
  if (navigator.sendBeacon) {
    navigator.sendBeacon('/api/analytics/vitals', body);
  } else {
    fetch('/api/analytics/vitals', {
      method: 'POST',
      body,
      keepalive: true,
    });
  }
}
```

## 이미지 최적화

```typescript
// src/components/OptimizedImage.tsx
import Image, { type ImageProps } from 'next/image';
import { useState } from 'react';

interface OptimizedImageProps extends Omit<ImageProps, 'onLoad'> {
  fallback?: string;
  lowQualityPlaceholder?: boolean;
}

export function OptimizedImage({
  src,
  alt,
  fallback = '/images/placeholder.jpg',
  lowQualityPlaceholder = true,
  ...props
}: OptimizedImageProps) {
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState(false);

  return (
    <div className="relative overflow-hidden">
      <Image
        src={error ? fallback : src}
        alt={alt}
        {...props}
        placeholder={lowQualityPlaceholder ? 'blur' : 'empty'}
        blurDataURL={
          lowQualityPlaceholder
            ? 'data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/2wBDAQkJCQwLDBgNDRgyIRwhMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjIyMjL/wAARCAAIAAoDASIAAhEBAxEB/8QAFgABAQEAAAAAAAAAAAAAAAAAAAMH/8QAIhAAAQMDAwUAAAAAAAAAAAAAAQACAwQREgUGIRMxQVFh/8QAFQEBAQAAAAAAAAAAAAAAAAAAAAH/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwDWNPvmsuaKofRQubI8NLc3DGZ9LlCgf//Z'
            : undefined
        }
        className={`transition-opacity duration-300 ${
          isLoading ? 'opacity-0' : 'opacity-100'
        }`}
        onLoad={() => setIsLoading(false)}
        onError={() => setError(true)}
      />
      {isLoading && (
        <div className="absolute inset-0 bg-gray-200 animate-pulse" />
      )}
    </div>
  );
}

// 이미지 사이즈 설정
export const imageSizes = {
  thumbnail: { width: 150, height: 150 },
  small: { width: 400, height: 300 },
  medium: { width: 800, height: 600 },
  large: { width: 1200, height: 900 },
  hero: { width: 1920, height: 1080 },
};
```

## 코드 스플리팅

```typescript
// src/utils/lazy-load.ts
import dynamic from 'next/dynamic';
import { ComponentType, Suspense } from 'react';

interface LazyOptions {
  loading?: ComponentType;
  ssr?: boolean;
}

export function lazyLoad<P extends object>(
  importFn: () => Promise<{ default: ComponentType<P> }>,
  options: LazyOptions = {}
) {
  const { loading: LoadingComponent, ssr = true } = options;

  return dynamic(importFn, {
    loading: LoadingComponent ? () => <LoadingComponent /> : undefined,
    ssr,
  });
}

// 사용 예시
// const HeavyChart = lazyLoad(() => import('@/components/HeavyChart'), {
//   loading: () => <ChartSkeleton />,
//   ssr: false,
// });

// Route-based code splitting
export const routeComponents = {
  Dashboard: lazyLoad(() => import('@/pages/Dashboard')),
  Analytics: lazyLoad(() => import('@/pages/Analytics'), { ssr: false }),
  Settings: lazyLoad(() => import('@/pages/Settings')),
};
```

## 리소스 힌트

```typescript
// src/utils/resource-hints.ts
type PrefetchPriority = 'high' | 'low' | 'auto';

// Preload critical resources
export function preloadResource(href: string, as: string, type?: string) {
  const link = document.createElement('link');
  link.rel = 'preload';
  link.href = href;
  link.as = as;
  if (type) link.type = type;
  document.head.appendChild(link);
}

// Prefetch for navigation
export function prefetchPage(href: string) {
  const link = document.createElement('link');
  link.rel = 'prefetch';
  link.href = href;
  document.head.appendChild(link);
}

// DNS prefetch
export function dnsPrefetch(hostname: string) {
  const link = document.createElement('link');
  link.rel = 'dns-prefetch';
  link.href = `//${hostname}`;
  document.head.appendChild(link);
}

// Preconnect to origins
export function preconnect(origin: string) {
  const link = document.createElement('link');
  link.rel = 'preconnect';
  link.href = origin;
  link.crossOrigin = 'anonymous';
  document.head.appendChild(link);
}

// 초기 설정
export function setupResourceHints() {
  // CDN 연결
  preconnect('https://cdn.example.com');
  preconnect('https://fonts.googleapis.com');

  // API 도메인 DNS prefetch
  dnsPrefetch('api.example.com');

  // 중요 폰트 preload
  preloadResource(
    '/fonts/Inter-var.woff2',
    'font',
    'font/woff2'
  );
}
```

## Next.js 최적화 설정

```typescript
// next.config.js
/** @type {import('next').NextConfig} */
const nextConfig = {
  // 이미지 최적화
  images: {
    formats: ['image/avif', 'image/webp'],
    deviceSizes: [640, 750, 828, 1080, 1200, 1920, 2048, 3840],
    imageSizes: [16, 32, 48, 64, 96, 128, 256, 384],
    minimumCacheTTL: 60 * 60 * 24 * 7, // 7일
    remotePatterns: [
      {
        protocol: 'https',
        hostname: 'cdn.example.com',
      },
    ],
  },

  // 번들 최적화
  experimental: {
    optimizePackageImports: ['lucide-react', '@headlessui/react'],
  },

  // 압축
  compress: true,

  // 헤더
  async headers() {
    return [
      {
        source: '/:all*(svg|jpg|png|webp|avif)',
        headers: [
          {
            key: 'Cache-Control',
            value: 'public, max-age=31536000, immutable',
          },
        ],
      },
      {
        source: '/_next/static/:path*',
        headers: [
          {
            key: 'Cache-Control',
            value: 'public, max-age=31536000, immutable',
          },
        ],
      },
    ];
  },

  // 번들 분석
  webpack: (config, { isServer }) => {
    if (process.env.ANALYZE === 'true') {
      const { BundleAnalyzerPlugin } = require('webpack-bundle-analyzer');
      config.plugins.push(
        new BundleAnalyzerPlugin({
          analyzerMode: 'static',
          reportFilename: isServer
            ? '../analyze/server.html'
            : './analyze/client.html',
        })
      );
    }
    return config;
  },
};

module.exports = nextConfig;
```

## 출력 형식

```
⚡ 성능 최적화 완료

Core Web Vitals:
├── LCP: 1.8s (목표: <2.5s) ✅
├── INP: 150ms (목표: <200ms) ✅
├── CLS: 0.05 (목표: <0.1) ✅
├── FCP: 1.2s (목표: <1.8s) ✅
└── TTFB: 400ms (목표: <800ms) ✅

최적화 적용:
✅ 이미지: AVIF/WebP 자동 변환
✅ 코드 스플리팅: 라우트 기반
✅ 리소스 힌트: preload, prefetch
✅ 캐싱: 정적 자산 1년
✅ 압축: gzip/brotli

번들 크기:
├── First Load JS: 85KB
├── Shared chunks: 65KB
└── Total: 150KB (목표: <200KB) ✅

Lighthouse 점수:
├── Performance: 95
├── Accessibility: 98
├── Best Practices: 100
└── SEO: 100
```

## 관련 명령어

- `/code-bundle` - 번들 분석
- `/test-performance` - 성능 테스트
- `/frontend-component` - 컴포넌트 개발
