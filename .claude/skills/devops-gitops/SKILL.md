---
name: devops-gitops
description: "GitOps 워크플로우 구현. ArgoCD, Flux 설정, 선언적 인프라, 자동 동기화. Use for GitOps workflow. Keywords: gitops, argocd, flux, declarative, sync."
---

# GitOps Workflow

GitOps 기반 배포 워크플로우를 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: repo-structure-designer
    trigger: 저장소 설계 시
    role: GitOps 저장소 구조 설계

  - name: sync-policy-generator
    trigger: 동기화 설정 시
    role: 동기화 정책 및 자동화 설정

  - name: drift-detector
    trigger: 드리프트 감지 시
    role: 선언 상태와 실제 상태 비교
```

## 저장소 구조

```
gitops-repo/
├── apps/
│   ├── base/
│   │   ├── app-a/
│   │   │   ├── deployment.yaml
│   │   │   ├── service.yaml
│   │   │   └── kustomization.yaml
│   │   └── app-b/
│   │       └── ...
│   └── overlays/
│       ├── development/
│       │   ├── kustomization.yaml
│       │   └── patches/
│       ├── staging/
│       │   └── ...
│       └── production/
│           └── ...
├── infrastructure/
│   ├── base/
│   │   ├── cert-manager/
│   │   ├── ingress-nginx/
│   │   └── monitoring/
│   └── overlays/
│       ├── development/
│       └── production/
├── clusters/
│   ├── development/
│   │   ├── apps.yaml
│   │   └── infrastructure.yaml
│   ├── staging/
│   └── production/
└── scripts/
    └── bootstrap.sh
```

## ArgoCD Application

```yaml
# clusters/production/apps.yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: my-app
  namespace: argocd
  finalizers:
    - resources-finalizer.argocd.argoproj.io
spec:
  project: default

  source:
    repoURL: https://github.com/org/gitops-repo.git
    targetRevision: main
    path: apps/overlays/production

  destination:
    server: https://kubernetes.default.svc
    namespace: my-app

  syncPolicy:
    automated:
      prune: true
      selfHeal: true
      allowEmpty: false
    syncOptions:
      - CreateNamespace=true
      - PrunePropagationPolicy=foreground
      - PruneLast=true
    retry:
      limit: 5
      backoff:
        duration: 5s
        factor: 2
        maxDuration: 3m

  # Health check
  ignoreDifferences:
    - group: apps
      kind: Deployment
      jsonPointers:
        - /spec/replicas

  # Notifications
  notifications:
    - trigger: on-sync-succeeded
      send:
        - slack-success
    - trigger: on-sync-failed
      send:
        - slack-failed
```

## ApplicationSet (멀티 환경)

```yaml
# clusters/appset-all-envs.yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: my-app-all-envs
  namespace: argocd
spec:
  generators:
    - list:
        elements:
          - env: development
            cluster: https://dev-cluster.example.com
            values:
              replicas: "1"
          - env: staging
            cluster: https://staging-cluster.example.com
            values:
              replicas: "2"
          - env: production
            cluster: https://prod-cluster.example.com
            values:
              replicas: "3"

  template:
    metadata:
      name: 'my-app-{{env}}'
      namespace: argocd
    spec:
      project: default
      source:
        repoURL: https://github.com/org/gitops-repo.git
        targetRevision: main
        path: 'apps/overlays/{{env}}'
      destination:
        server: '{{cluster}}'
        namespace: my-app
      syncPolicy:
        automated:
          prune: true
          selfHeal: true
```

## Flux 설정

```yaml
# clusters/production/flux-system/gotk-sync.yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: flux-system
  namespace: flux-system
spec:
  interval: 1m
  url: https://github.com/org/gitops-repo.git
  ref:
    branch: main
  secretRef:
    name: flux-system

---
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: apps
  namespace: flux-system
spec:
  interval: 10m
  path: ./apps/overlays/production
  prune: true
  sourceRef:
    kind: GitRepository
    name: flux-system
  healthChecks:
    - apiVersion: apps/v1
      kind: Deployment
      name: my-app
      namespace: my-app
  timeout: 3m
  retryInterval: 1m

---
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: infrastructure
  namespace: flux-system
spec:
  interval: 10m
  path: ./infrastructure/overlays/production
  prune: true
  sourceRef:
    kind: GitRepository
    name: flux-system
  dependsOn:
    - name: apps  # infrastructure는 apps 이후에 적용
```

## Kustomization 예제

```yaml
# apps/base/app-a/kustomization.yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

resources:
  - deployment.yaml
  - service.yaml
  - configmap.yaml

commonLabels:
  app.kubernetes.io/name: app-a
  app.kubernetes.io/managed-by: kustomize

---
# apps/overlays/production/kustomization.yaml
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization

namespace: my-app-prod

resources:
  - ../../base/app-a

replicas:
  - name: app-a
    count: 3

images:
  - name: app-a
    newName: registry.example.com/app-a
    newTag: v1.2.3

patches:
  - path: patches/deployment-resources.yaml

configMapGenerator:
  - name: app-config
    behavior: merge
    literals:
      - NODE_ENV=production
      - LOG_LEVEL=info
```

## 배포 스크립트

```bash
#!/bin/bash
# scripts/bootstrap.sh

CLUSTER=$1
REPO_URL=${2:-"https://github.com/org/gitops-repo.git"}

if [ -z "$CLUSTER" ]; then
  echo "Usage: bootstrap.sh <cluster> [repo-url]"
  echo "Clusters: development, staging, production"
  exit 1
fi

echo "🚀 Bootstrapping GitOps for $CLUSTER"

# ArgoCD 설치
echo "Installing ArgoCD..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# ArgoCD 준비 대기
echo "Waiting for ArgoCD..."
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd

# 초기 비밀번호 출력
ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
echo "ArgoCD Admin Password: $ARGOCD_PASSWORD"

# App of Apps 적용
echo "Applying App of Apps..."
kubectl apply -f - <<EOF
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: root
  namespace: argocd
spec:
  project: default
  source:
    repoURL: $REPO_URL
    targetRevision: main
    path: clusters/$CLUSTER
  destination:
    server: https://kubernetes.default.svc
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
EOF

echo "✅ GitOps bootstrap complete!"
echo ""
echo "Access ArgoCD:"
echo "  kubectl port-forward svc/argocd-server -n argocd 8080:443"
echo "  URL: https://localhost:8080"
echo "  Username: admin"
echo "  Password: $ARGOCD_PASSWORD"
```

## 출력 형식

```
🔄 GitOps 워크플로우 설정 완료

도구: ArgoCD

저장소 구조:
├── apps/ (애플리케이션)
│   ├── base/ (기본 매니페스트)
│   └── overlays/ (환경별 설정)
├── infrastructure/ (인프라 컴포넌트)
└── clusters/ (클러스터별 설정)

환경:
├── development: auto-sync ✅
├── staging: auto-sync ✅
└── production: manual-sync ⏸️

동기화 정책:
- Automated: 자동 동기화
- Self Heal: 드리프트 자동 복구
- Prune: 삭제된 리소스 정리

알림 설정:
- 성공: #deployments-success
- 실패: #deployments-alerts

배포 방법:
1. Git에 변경사항 커밋
2. ArgoCD가 자동 감지
3. 동기화 및 배포
```

## 관련 명령어

- `/devops-cd` - CD 파이프라인
- `/devops-k8s` - Kubernetes 배포
- `/devops-terraform` - 인프라 프로비저닝
