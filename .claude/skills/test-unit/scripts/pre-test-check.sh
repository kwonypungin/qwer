#!/bin/bash
# pre-test-check.sh
# 테스트 실행 전 환경 검증 스크립트

set -e

echo "🔍 테스트 환경 검증 중..."

# Node.js 버전 확인
NODE_VERSION=$(node -v)
echo "Node.js: $NODE_VERSION"

# 패키지 매니저 확인
if [ -f "pnpm-lock.yaml" ]; then
  PKG_MANAGER="pnpm"
elif [ -f "yarn.lock" ]; then
  PKG_MANAGER="yarn"
else
  PKG_MANAGER="npm"
fi
echo "Package Manager: $PKG_MANAGER"

# 테스트 프레임워크 확인
if [ -f "vitest.config.ts" ] || [ -f "vitest.config.js" ]; then
  TEST_FRAMEWORK="vitest"
elif [ -f "jest.config.ts" ] || [ -f "jest.config.js" ]; then
  TEST_FRAMEWORK="jest"
else
  echo "⚠️ 테스트 프레임워크 설정 파일이 없습니다."
  exit 1
fi
echo "Test Framework: $TEST_FRAMEWORK"

# 의존성 설치 확인
if [ ! -d "node_modules" ]; then
  echo "📦 의존성 설치 중..."
  $PKG_MANAGER install
fi

# TypeScript 컴파일 확인
if [ -f "tsconfig.json" ]; then
  echo "🔧 TypeScript 타입 체크..."
  npx tsc --noEmit --skipLibCheck 2>/dev/null || echo "⚠️ 타입 에러 존재 (테스트는 계속 진행)"
fi

echo "✅ 테스트 환경 준비 완료"
