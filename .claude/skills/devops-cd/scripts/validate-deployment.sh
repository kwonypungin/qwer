#!/bin/bash
# CD 배포 구성 검증 스크립트

set -e

echo "🔍 CD 배포 구성 검증 시작..."

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ERRORS=0
WARNINGS=0

# ArgoCD 매니페스트 검증
validate_argocd() {
    echo ""
    echo "📦 ArgoCD 매니페스트 검증..."

    if [ -d "argocd" ]; then
        for file in argocd/*.yaml; do
            if [ -f "$file" ]; then
                echo "  검사 중: $file"

                # YAML 문법 검사
                if ! yq e '.' "$file" > /dev/null 2>&1; then
                    echo -e "  ${RED}❌ YAML 문법 오류: $file${NC}"
                    ((ERRORS++))
                    continue
                fi

                # Application 필수 필드 검사
                if grep -q "kind: Application" "$file"; then
                    if ! yq e '.spec.source.repoURL' "$file" | grep -q "http"; then
                        echo -e "  ${YELLOW}⚠️ repoURL이 설정되지 않음: $file${NC}"
                        ((WARNINGS++))
                    fi

                    if ! yq e '.spec.destination.server' "$file" | grep -q "."; then
                        echo -e "  ${RED}❌ destination.server 필수: $file${NC}"
                        ((ERRORS++))
                    fi
                fi

                echo -e "  ${GREEN}✓ $file${NC}"
            fi
        done
    else
        echo "  ℹ️ argocd 디렉토리 없음 (선택사항)"
    fi
}

# Flux 매니페스트 검증
validate_flux() {
    echo ""
    echo "📦 Flux 매니페스트 검증..."

    if [ -d "flux" ]; then
        for file in flux/*.yaml; do
            if [ -f "$file" ]; then
                echo "  검사 중: $file"

                # YAML 문법 검사
                if ! yq e '.' "$file" > /dev/null 2>&1; then
                    echo -e "  ${RED}❌ YAML 문법 오류: $file${NC}"
                    ((ERRORS++))
                    continue
                fi

                # GitRepository 검사
                if grep -q "kind: GitRepository" "$file"; then
                    if ! yq e '.spec.url' "$file" | grep -q "http\|git@"; then
                        echo -e "  ${RED}❌ Git URL 필수: $file${NC}"
                        ((ERRORS++))
                    fi
                fi

                echo -e "  ${GREEN}✓ $file${NC}"
            fi
        done
    else
        echo "  ℹ️ flux 디렉토리 없음 (선택사항)"
    fi
}

# Rollout 매니페스트 검증
validate_rollout() {
    echo ""
    echo "📦 Rollout 매니페스트 검증..."

    find . -name "*rollout*.yaml" -type f 2>/dev/null | while read -r file; do
        echo "  검사 중: $file"

        if grep -q "kind: Rollout" "$file"; then
            # strategy 필수
            if ! yq e '.spec.strategy' "$file" | grep -q "canary\|blueGreen"; then
                echo -e "  ${RED}❌ strategy (canary/blueGreen) 필수: $file${NC}"
                ((ERRORS++))
            fi

            # replicas 권장
            if ! yq e '.spec.replicas' "$file" | grep -q "[0-9]"; then
                echo -e "  ${YELLOW}⚠️ replicas 설정 권장: $file${NC}"
                ((WARNINGS++))
            fi
        fi

        echo -e "  ${GREEN}✓ $file${NC}"
    done
}

# GitHub Actions CD 워크플로우 검증
validate_github_cd() {
    echo ""
    echo "📦 GitHub Actions CD 워크플로우 검증..."

    if [ -f ".github/workflows/cd.yml" ]; then
        echo "  검사 중: .github/workflows/cd.yml"

        # 필수 이벤트 트리거
        if ! grep -q "push:" .github/workflows/cd.yml; then
            echo -e "  ${YELLOW}⚠️ push 트리거 권장${NC}"
            ((WARNINGS++))
        fi

        # 이미지 빌드 단계
        if ! grep -q "docker/build-push-action" .github/workflows/cd.yml; then
            echo -e "  ${YELLOW}⚠️ Docker 빌드 액션 권장${NC}"
            ((WARNINGS++))
        fi

        echo -e "  ${GREEN}✓ .github/workflows/cd.yml${NC}"
    else
        echo "  ℹ️ CD 워크플로우 파일 없음"
    fi
}

# 검증 실행
validate_argocd
validate_flux
validate_rollout
validate_github_cd

# 결과 요약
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
