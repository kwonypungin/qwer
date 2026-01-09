#!/bin/bash
# Kubernetes 매니페스트 검증 스크립트

set -e

echo "🔍 Kubernetes 매니페스트 검증 시작..."

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ERRORS=0
WARNINGS=0

# YAML 문법 검증
validate_yaml() {
    echo ""
    echo "📦 YAML 문법 검증..."

    find . -name "*.yaml" -o -name "*.yml" | grep -E "(k8s|charts)" | while read -r file; do
        if ! yq e '.' "$file" > /dev/null 2>&1; then
            echo -e "  ${RED}❌ YAML 오류: $file${NC}"
            ((ERRORS++))
        fi
    done
}

# Kubernetes 스키마 검증
validate_k8s_schema() {
    echo ""
    echo "📦 Kubernetes 스키마 검증..."

    if command -v kubeconform &> /dev/null; then
        find . -path "*/k8s/*.yaml" -type f | while read -r file; do
            echo "  검사 중: $file"
            if ! kubeconform -strict "$file" 2>/dev/null; then
                echo -e "  ${YELLOW}⚠️ 스키마 검증 실패: $file${NC}"
                ((WARNINGS++))
            else
                echo -e "  ${GREEN}✓ $file${NC}"
            fi
        done
    else
        echo "  ℹ️ kubeconform 미설치 (권장: brew install kubeconform)"
    fi
}

# 리소스 설정 검증
validate_resources() {
    echo ""
    echo "📦 리소스 설정 검증..."

    find . -name "deployment.yaml" -type f | while read -r file; do
        echo "  검사 중: $file"

        # 리소스 요청/제한 확인
        if ! grep -q "resources:" "$file"; then
            echo -e "  ${YELLOW}⚠️ 리소스 설정 누락: $file${NC}"
            ((WARNINGS++))
        fi

        # 프로브 확인
        if ! grep -q "livenessProbe:" "$file"; then
            echo -e "  ${YELLOW}⚠️ livenessProbe 누락: $file${NC}"
            ((WARNINGS++))
        fi

        if ! grep -q "readinessProbe:" "$file"; then
            echo -e "  ${YELLOW}⚠️ readinessProbe 누락: $file${NC}"
            ((WARNINGS++))
        fi
    done
}

# Helm 차트 검증
validate_helm() {
    echo ""
    echo "📦 Helm 차트 검증..."

    if [ -d "charts" ]; then
        for chart_dir in charts/*/; do
            if [ -f "${chart_dir}Chart.yaml" ]; then
                echo "  검사 중: $chart_dir"
                if command -v helm &> /dev/null; then
                    if ! helm lint "$chart_dir" > /dev/null 2>&1; then
                        echo -e "  ${YELLOW}⚠️ Helm lint 경고: $chart_dir${NC}"
                        ((WARNINGS++))
                    else
                        echo -e "  ${GREEN}✓ $chart_dir${NC}"
                    fi
                fi
            fi
        done
    else
        echo "  ℹ️ charts 디렉토리 없음"
    fi
}

# Kustomize 검증
validate_kustomize() {
    echo ""
    echo "📦 Kustomize 검증..."

    find . -name "kustomization.yaml" -type f | while read -r file; do
        dir=$(dirname "$file")
        echo "  검사 중: $dir"

        if command -v kustomize &> /dev/null; then
            if ! kustomize build "$dir" > /dev/null 2>&1; then
                echo -e "  ${RED}❌ Kustomize 빌드 실패: $dir${NC}"
                ((ERRORS++))
            else
                echo -e "  ${GREEN}✓ $dir${NC}"
            fi
        else
            if ! kubectl kustomize "$dir" > /dev/null 2>&1; then
                echo -e "  ${RED}❌ Kustomize 빌드 실패: $dir${NC}"
                ((ERRORS++))
            else
                echo -e "  ${GREEN}✓ $dir${NC}"
            fi
        fi
    done
}

# 보안 검사
validate_security() {
    echo ""
    echo "📦 보안 설정 검증..."

    find . -name "deployment.yaml" -type f | while read -r file; do
        # 특권 컨테이너 검사
        if grep -q "privileged: true" "$file"; then
            echo -e "  ${RED}❌ 특권 컨테이너 감지: $file${NC}"
            ((ERRORS++))
        fi

        # root 실행 검사
        if grep -q "runAsUser: 0" "$file"; then
            echo -e "  ${YELLOW}⚠️ root 사용자 실행: $file${NC}"
            ((WARNINGS++))
        fi
    done

    # Secret 평문 검사
    find . -name "secret.yaml" -type f | while read -r file; do
        if grep -q "stringData:" "$file"; then
            echo -e "  ${YELLOW}⚠️ 평문 시크릿 (stringData): $file${NC}"
            ((WARNINGS++))
        fi
    done
}

# 실행
validate_yaml
validate_k8s_schema
validate_resources
validate_helm
validate_kustomize
validate_security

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
