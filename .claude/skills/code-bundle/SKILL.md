---
name: code-bundle
description: "번들 크기 분석 및 최적화. 청크 분석, 트리쉐이킹, 코드 스플리팅. Use for bundle analysis, tree-shaking, code splitting. Keywords: bundle, webpack, vite, rollup, chunk, tree-shake, split."
---

# Bundle Analyzer

프론트엔드 번들을 분석하고 최적화 방안을 제시합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: bundle-analyzer
    trigger: 번들 분석 시
    role: 번들 구성 및 크기 분석

  - name: dependency-auditor
    trigger: 의존성 분석 시
    role: 무거운 의존성 및 중복 탐지

  - name: optimization-advisor
    trigger: 최적화 제안 시
    role: 트리쉐이킹, 코드 스플리팅 제안
```

## 분석 도구

### Vite Bundle Analysis

```typescript
// vite.config.ts
import { defineConfig } from 'vite';
import { visualizer } from 'rollup-plugin-visualizer';

export default defineConfig({
  plugins: [
    visualizer({
      filename: 'bundle-stats.html',
      open: true,
      gzipSize: true,
      brotliSize: true,
    }),
  ],
  build: {
    rollupOptions: {
      output: {
        manualChunks: {
          vendor: ['react', 'react-dom'],
          utils: ['lodash', 'date-fns'],
        },
      },
    },
  },
});
```

### Webpack Bundle Analyzer

```javascript
// webpack.config.js
const BundleAnalyzerPlugin = require('webpack-bundle-analyzer').BundleAnalyzerPlugin;

module.exports = {
  plugins: [
    new BundleAnalyzerPlugin({
      analyzerMode: 'static',
      reportFilename: 'bundle-report.html',
      openAnalyzer: false,
    }),
  ],
};
```

## 번들 분석 결과

```yaml
bundleAnalysis:
  summary:
    totalSize: 2.5MB
    gzipSize: 750KB
    brotliSize: 620KB
    chunks: 12

  chunks:
    - name: 'main'
      size: 450KB
      gzip: 135KB
      modules: 85

    - name: 'vendor'
      size: 1.2MB
      gzip: 380KB
      modules: 45
      heaviest:
        - 'moment.js': 280KB
        - 'lodash': 180KB
        - 'antd': 350KB

    - name: 'page-home'
      size: 120KB
      gzip: 38KB
      modules: 25

    - name: 'page-dashboard'
      size: 280KB
      gzip: 85KB
      modules: 42

  dependencies:
    heaviest:
      - name: 'antd'
        size: 350KB
        used: 15%
        suggestion: '필요한 컴포넌트만 import'

      - name: 'moment.js'
        size: 280KB
        used: 5%
        suggestion: 'day.js로 대체 (2KB)'

      - name: 'lodash'
        size: 180KB
        used: 10%
        suggestion: 'lodash-es 또는 개별 import'

    duplicates:
      - name: 'tslib'
        versions: ['1.14.1', '2.5.0']
        wastedSize: 15KB

      - name: 'core-js'
        versions: ['3.25.0', '3.30.0']
        wastedSize: 120KB
```

## 최적화 제안

```yaml
optimizations:
  treeshaking:
    - package: 'lodash'
      before: 'import _ from "lodash"'
      after: 'import { debounce, throttle } from "lodash-es"'
      savings: '170KB'

    - package: 'antd'
      before: 'import { Button, Table } from "antd"'
      after: |
        import Button from 'antd/es/button';
        import Table from 'antd/es/table';
      savings: '300KB'

  codeSplitting:
    - route: '/dashboard'
      current: 'eager loading'
      suggestion: 'React.lazy + Suspense'
      code: |
        const Dashboard = React.lazy(() => import('./pages/Dashboard'));

        <Suspense fallback={<Loading />}>
          <Dashboard />
        </Suspense>
      savings: '280KB initial'

    - library: 'chart.js'
      current: 'main bundle'
      suggestion: 'dynamic import'
      code: |
        const loadChart = async () => {
          const { Chart } = await import('chart.js');
          return Chart;
        };
      savings: '180KB initial'

  replacement:
    - from: 'moment.js (280KB)'
      to: 'day.js (2KB)'
      savings: '278KB'
      migration: |
        // Before
        import moment from 'moment';
        moment().format('YYYY-MM-DD');

        // After
        import dayjs from 'dayjs';
        dayjs().format('YYYY-MM-DD');

    - from: 'lodash (180KB)'
      to: 'Native/individual (5KB)'
      savings: '175KB'

  compression:
    - method: 'Brotli'
      currentSize: '750KB (gzip)'
      newSize: '620KB (brotli)'
      savings: '17%'
```

## 코드 스플리팅 전략

```yaml
splittingStrategy:
  vendor:
    description: '자주 변경되지 않는 라이브러리'
    includes: ['react', 'react-dom', 'react-router']
    cacheStrategy: 'long-term'

  common:
    description: '여러 페이지에서 공유되는 코드'
    threshold: 2  # 2개 이상 청크에서 사용
    minSize: 20KB

  routes:
    description: '페이지별 코드'
    strategy: 'lazy-loading'
    preload: 'viewport'

  features:
    description: '선택적 기능'
    includes: ['chart', 'editor', 'pdf-viewer']
    strategy: 'on-demand'
```

## 출력 형식

```
📦 번들 분석 완료

현재 크기:
- Total: 2.5MB
- Gzip: 750KB
- Brotli: 620KB

청크 구성:
┌──────────────────┬─────────┬─────────┐
│ Chunk            │ Size    │ Gzip    │
├──────────────────┼─────────┼─────────┤
│ vendor           │ 1.2MB   │ 380KB   │
│ main             │ 450KB   │ 135KB   │
│ page-dashboard   │ 280KB   │ 85KB    │
│ page-home        │ 120KB   │ 38KB    │
└──────────────────┴─────────┴─────────┘

무거운 의존성:
1. antd: 350KB (15% 사용)
2. moment.js: 280KB (5% 사용)
3. lodash: 180KB (10% 사용)

중복 패키지:
- tslib: 2 버전 (15KB 낭비)
- core-js: 2 버전 (120KB 낭비)

최적화 기회:
┌────────────────────────────┬───────────┐
│ 최적화                     │ 절감      │
├────────────────────────────┼───────────┤
│ moment → day.js            │ -278KB    │
│ antd 트리쉐이킹            │ -300KB    │
│ lodash 개별 import         │ -170KB    │
│ Dashboard 코드 스플리팅    │ -280KB    │
│ 중복 제거                  │ -135KB    │
└────────────────────────────┴───────────┘

예상 최종 크기:
- Current: 750KB (gzip)
- Optimized: 320KB (gzip)
- 절감: 57%

생성된 파일:
- bundle-stats.html (시각화)
- reports/bundle-analysis.md
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Bash:npm run build",
        "command": "npx source-map-explorer dist/*.js --html report.html"
      }
    ]
  }
}
```

## 관련 명령어

- `/optimize` - 성능 최적화
- `/code-metrics` - 코드 메트릭
- `/devops-ci` - CI 파이프라인
