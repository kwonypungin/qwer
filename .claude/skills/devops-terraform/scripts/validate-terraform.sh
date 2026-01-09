#!/bin/bash
# Terraform 구성 검증 스크립트

set -e

echo "🔍 Terraform 구성 검증 시작..."

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ERRORS=0
WARNINGS=0

# Terraform 포맷 검사
validate_format() {
    echo ""
    echo "📦 Terraform 포맷 검증..."

    if command -v terraform &> /dev/null; then
        if ! terraform fmt -check -recursive . 2>/dev/null; then
            echo -e "  ${YELLOW}⚠️ 포맷 수정 필요 (terraform fmt -recursive)${NC}"
            ((WARNINGS++))
        else
            echo -e "  ${GREEN}✓ 포맷 정상${NC}"
        fi
    else
        echo "  ℹ️ terraform 미설치"
    fi
}

# Terraform 검증
validate_terraform() {
    echo ""
    echo "📦 Terraform 구문 검증..."

    find . -name "*.tf" -type f | head -20 | while read -r file; do
        dir=$(dirname "$file")
        echo "  검사 중: $dir"

        if [ -f "$dir/main.tf" ]; then
            cd "$dir"
            if terraform validate 2>/dev/null; then
                echo -e "  ${GREEN}✓ $dir${NC}"
            else
                echo -e "  ${YELLOW}⚠️ 검증 필요: $dir (terraform init 필요)${NC}"
                ((WARNINGS++))
            fi
            cd - > /dev/null
        fi
    done
}

# TFLint 검사
validate_tflint() {
    echo ""
    echo "📦 TFLint 검사..."

    if command -v tflint &> /dev/null; then
        find . -name "*.tf" -exec dirname {} \; | sort -u | head -10 | while read -r dir; do
            echo "  검사 중: $dir"
            if tflint "$dir" 2>/dev/null; then
                echo -e "  ${GREEN}✓ $dir${NC}"
            else
                echo -e "  ${YELLOW}⚠️ 린트 경고: $dir${NC}"
                ((WARNINGS++))
            fi
        done
    else
        echo "  ℹ️ tflint 미설치 (권장: brew install tflint)"
    fi
}

# TFSec 보안 검사
validate_tfsec() {
    echo ""
    echo "📦 TFSec 보안 검사..."

    if command -v tfsec &> /dev/null; then
        if ! tfsec . --minimum-severity HIGH 2>/dev/null; then
            echo -e "  ${YELLOW}⚠️ 보안 이슈 발견${NC}"
            ((WARNINGS++))
        else
            echo -e "  ${GREEN}✓ 보안 검사 통과${NC}"
        fi
    else
        echo "  ℹ️ tfsec 미설치 (권장: brew install tfsec)"
    fi
}

# 모듈 구조 검사
validate_modules() {
    echo ""
    echo "📦 모듈 구조 검증..."

    if [ -d "modules" ]; then
        for module_dir in modules/*/; do
            if [ -d "$module_dir" ]; then
                echo "  검사 중: $module_dir"

                # 필수 파일 확인
                for required in "main.tf" "variables.tf" "outputs.tf"; do
                    if [ ! -f "${module_dir}${required}" ]; then
                        echo -e "  ${YELLOW}⚠️ 필수 파일 누락: ${required}${NC}"
                        ((WARNINGS++))
                    fi
                done

                # README 권장
                if [ ! -f "${module_dir}README.md" ]; then
                    echo -e "  ${YELLOW}⚠️ README.md 권장: $module_dir${NC}"
                    ((WARNINGS++))
                fi

                echo -e "  ${GREEN}✓ $module_dir${NC}"
            fi
        done
    else
        echo "  ℹ️ modules 디렉토리 없음"
    fi
}

# 민감한 정보 검사
validate_secrets() {
    echo ""
    echo "📦 민감한 정보 검사..."

    # 하드코딩된 시크릿 패턴
    patterns=(
        "password\s*=\s*\""
        "secret\s*=\s*\""
        "api_key\s*=\s*\""
        "access_key\s*=\s*\"[A-Z0-9]"
    )

    for pattern in "${patterns[@]}"; do
        if grep -r -E "$pattern" --include="*.tf" . 2>/dev/null | grep -v "variable\|example\|#"; then
            echo -e "  ${RED}❌ 하드코딩된 시크릿 발견!${NC}"
            ((ERRORS++))
        fi
    done

    if [ $ERRORS -eq 0 ]; then
        echo -e "  ${GREEN}✓ 시크릿 검사 통과${NC}"
    fi
}

# 비용 추정
estimate_cost() {
    echo ""
    echo "📦 비용 추정..."

    if command -v infracost &> /dev/null; then
        infracost breakdown --path . --format table 2>/dev/null || echo "  ℹ️ 비용 추정 불가"
    else
        echo "  ℹ️ infracost 미설치 (권장: brew install infracost)"
    fi
}

# 실행
validate_format
validate_tflint
validate_tfsec
validate_modules
validate_secrets

# 결과
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 검증 결과"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $ERRORS -eq 0 ] && [ $WARNINGS -eq 0 ]; then
    echo -e "${GREEN}✅ 모든 검증 통과!${NC}"
    exit 0
elif [ $ERRORS -eq 0 ]; then
    echo -e "${YELLOW}⚠️ 경고: ${WARNINGS}건${NC}"
    exit 0
else
    echo -e "${RED}❌ 오류: ${ERRORS}건${NC}"
    echo -e "${YELLOW}⚠️ 경고: ${WARNINGS}건${NC}"
    exit 1
fi
