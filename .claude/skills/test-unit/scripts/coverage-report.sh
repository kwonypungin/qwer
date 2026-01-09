#!/bin/bash
# coverage-report.sh
# 테스트 커버리지 리포트 생성 및 분석

set -e

COVERAGE_DIR="coverage"
THRESHOLD=80

echo "📊 커버리지 리포트 생성 중..."

# 커버리지 데이터 확인
if [ ! -d "$COVERAGE_DIR" ]; then
  echo "❌ 커버리지 데이터가 없습니다. 테스트를 먼저 실행하세요."
  exit 1
fi

# 커버리지 요약 추출
if [ -f "$COVERAGE_DIR/coverage-summary.json" ]; then
  LINES=$(jq '.total.lines.pct' "$COVERAGE_DIR/coverage-summary.json")
  BRANCHES=$(jq '.total.branches.pct' "$COVERAGE_DIR/coverage-summary.json")
  FUNCTIONS=$(jq '.total.functions.pct' "$COVERAGE_DIR/coverage-summary.json")
  STATEMENTS=$(jq '.total.statements.pct' "$COVERAGE_DIR/coverage-summary.json")

  echo ""
  echo "📈 커버리지 요약"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "Statements: ${STATEMENTS}%"
  echo "Branches:   ${BRANCHES}%"
  echo "Functions:  ${FUNCTIONS}%"
  echo "Lines:      ${LINES}%"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━"

  # 임계값 검사
  if (( $(echo "$LINES < $THRESHOLD" | bc -l) )); then
    echo "⚠️ 라인 커버리지가 ${THRESHOLD}% 미만입니다."
  else
    echo "✅ 커버리지 임계값 통과"
  fi
fi

# HTML 리포트 경로 출력
if [ -f "$COVERAGE_DIR/lcov-report/index.html" ]; then
  echo ""
  echo "📄 HTML 리포트: file://$(pwd)/$COVERAGE_DIR/lcov-report/index.html"
fi

# 미커버 파일 목록
echo ""
echo "📋 미커버 영역 (상위 5개)"
if [ -f "$COVERAGE_DIR/lcov.info" ]; then
  grep -E "^SF:" "$COVERAGE_DIR/lcov.info" | head -5 | sed 's/^SF:/  - /'
fi

echo ""
echo "✅ 커버리지 분석 완료"
