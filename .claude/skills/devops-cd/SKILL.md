---
name: devops-cd
description: "CD 파이프라인 설계 및 구성. ArgoCD, Flux, Spinnaker 지원. GitOps 기반 배포 자동화. Use for CD pipeline setup, deployment automation. Keywords: cd, continuous-deployment, argocd, flux, gitops, deployment."
---

# CD Pipeline

CD(Continuous Deployment) 파이프라인을 설계하고 GitOps 기반 배포를 자동화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: deployment-designer
    trigger: 배포 전략 설계 시
    role: Blue-Green, Canary, Rolling 배포 전략 설계

  - name: gitops-generator
    trigger: GitOps 구성 시
    role: ArgoCD, Flux 매니페스트 생성

  - name: rollback-planner
    trigger: 롤백 계획 시
    role: 자동 롤백 전략 및 트리거 설정
```

## 실행 컨텍스트

### 자동 로드 파일
- `package.json` - 프로젝트 설정
- `conductor/tech-stack.md` - 기술 스택
- `.github/workflows/*.yml` - 기존 워크플로우

## ArgoCD 구성

### Application 매니페스트

```yaml
# argocd/application.yaml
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
    repoURL: https://github.com/org/my-app.git
    targetRevision: HEAD
    path: k8s/overlays/production

  destination:
    server: https://kubernetes.default.svc
    namespace: production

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

  ignoreDifferences:
    - group: apps
      kind: Deployment
      jsonPointers:
        - /spec/replicas
```

### ApplicationSet (멀티 환경)

```yaml
# argocd/applicationset.yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: my-app-set
  namespace: argocd
spec:
  generators:
    - list:
        elements:
          - env: development
            cluster: dev-cluster
            revision: develop
          - env: staging
            cluster: staging-cluster
            revision: release/*
          - env: production
            cluster: prod-cluster
            revision: main

  template:
    metadata:
      name: 'my-app-{{env}}'
    spec:
      project: default
      source:
        repoURL: https://github.com/org/my-app.git
        targetRevision: '{{revision}}'
        path: 'k8s/overlays/{{env}}'
      destination:
        server: '{{cluster}}'
        namespace: '{{env}}'
      syncPolicy:
        automated:
          prune: true
          selfHeal: true
```

## Flux CD 구성

### GitRepository

```yaml
# flux/git-repository.yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: my-app
  namespace: flux-system
spec:
  interval: 1m
  url: https://github.com/org/my-app
  ref:
    branch: main
  secretRef:
    name: github-token
```

### Kustomization

```yaml
# flux/kustomization.yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: my-app
  namespace: flux-system
spec:
  interval: 10m
  targetNamespace: production
  sourceRef:
    kind: GitRepository
    name: my-app
  path: ./k8s/overlays/production
  prune: true
  healthChecks:
    - apiVersion: apps/v1
      kind: Deployment
      name: my-app
      namespace: production
  timeout: 2m
  postBuild:
    substitute:
      IMAGE_TAG: ${GIT_COMMIT:0:7}
```

### HelmRelease

```yaml
# flux/helm-release.yaml
apiVersion: helm.toolkit.fluxcd.io/v2beta2
kind: HelmRelease
metadata:
  name: my-app
  namespace: production
spec:
  interval: 5m
  chart:
    spec:
      chart: ./charts/my-app
      sourceRef:
        kind: GitRepository
        name: my-app
        namespace: flux-system
  values:
    replicaCount: 3
    image:
      repository: myregistry/my-app
      tag: latest
    resources:
      limits:
        cpu: "1"
        memory: 512Mi
      requests:
        cpu: "0.5"
        memory: 256Mi
  upgrade:
    remediation:
      retries: 3
  rollback:
    timeout: 5m
    cleanupOnFail: true
```

## 배포 전략

### Blue-Green Deployment

```yaml
# k8s/blue-green/deployment.yaml
apiVersion: argoproj.io/v1alpha1
kind: Rollout
metadata:
  name: my-app
spec:
  replicas: 3
  revisionHistoryLimit: 2
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
        - name: my-app
          image: myregistry/my-app:v2
          ports:
            - containerPort: 8080
  strategy:
    blueGreen:
      activeService: my-app-active
      previewService: my-app-preview
      autoPromotionEnabled: false
      scaleDownDelaySeconds: 30
      prePromotionAnalysis:
        templates:
          - templateName: success-rate
        args:
          - name: service-name
            value: my-app-preview
```

### Canary Deployment

```yaml
# k8s/canary/rollout.yaml
apiVersion: argoproj.io/v1alpha1
kind: Rollout
metadata:
  name: my-app
spec:
  replicas: 10
  selector:
    matchLabels:
      app: my-app
  template:
    metadata:
      labels:
        app: my-app
    spec:
      containers:
        - name: my-app
          image: myregistry/my-app:v2
  strategy:
    canary:
      maxSurge: "25%"
      maxUnavailable: 0
      steps:
        - setWeight: 10
        - pause: {duration: 2m}
        - setWeight: 25
        - pause: {duration: 5m}
        - setWeight: 50
        - pause: {duration: 10m}
        - setWeight: 75
        - pause: {duration: 10m}
      analysis:
        templates:
          - templateName: success-rate
        startingStep: 2
        args:
          - name: service-name
            value: my-app-canary
      trafficRouting:
        istio:
          virtualService:
            name: my-app-vsvc
            routes:
              - primary
```

### AnalysisTemplate

```yaml
# k8s/analysis/success-rate.yaml
apiVersion: argoproj.io/v1alpha1
kind: AnalysisTemplate
metadata:
  name: success-rate
spec:
  args:
    - name: service-name
  metrics:
    - name: success-rate
      interval: 1m
      successCondition: result[0] >= 0.95
      failureLimit: 3
      provider:
        prometheus:
          address: http://prometheus:9090
          query: |
            sum(rate(http_requests_total{service="{{args.service-name}}",status=~"2.*"}[5m]))
            /
            sum(rate(http_requests_total{service="{{args.service-name}}"}[5m]))
    - name: latency-p99
      interval: 1m
      successCondition: result[0] < 500
      failureLimit: 3
      provider:
        prometheus:
          address: http://prometheus:9090
          query: |
            histogram_quantile(0.99, sum(rate(http_request_duration_seconds_bucket{service="{{args.service-name}}"}[5m])) by (le))
```

## GitHub Actions CD

```yaml
# .github/workflows/cd.yml
name: CD

on:
  push:
    branches: [main]
    tags: ['v*']

env:
  REGISTRY: ghcr.io
  IMAGE_NAME: ${{ github.repository }}

jobs:
  build-and-push:
    runs-on: ubuntu-latest
    outputs:
      image-tag: ${{ steps.meta.outputs.tags }}

    steps:
      - uses: actions/checkout@v4

      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3

      - name: Log in to Container Registry
        uses: docker/login-action@v3
        with:
          registry: ${{ env.REGISTRY }}
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - name: Extract metadata
        id: meta
        uses: docker/metadata-action@v5
        with:
          images: ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}
          tags: |
            type=sha,prefix=
            type=ref,event=branch
            type=semver,pattern={{version}}

      - name: Build and push
        uses: docker/build-push-action@v5
        with:
          context: .
          push: true
          tags: ${{ steps.meta.outputs.tags }}
          labels: ${{ steps.meta.outputs.labels }}
          cache-from: type=gha
          cache-to: type=gha,mode=max

  update-manifest:
    needs: build-and-push
    runs-on: ubuntu-latest
    steps:
      - name: Checkout manifest repo
        uses: actions/checkout@v4
        with:
          repository: org/k8s-manifests
          token: ${{ secrets.MANIFEST_REPO_TOKEN }}

      - name: Update image tag
        run: |
          cd overlays/production
          kustomize edit set image myapp=${{ needs.build-and-push.outputs.image-tag }}

      - name: Commit and push
        run: |
          git config user.name "GitHub Actions"
          git config user.email "actions@github.com"
          git add .
          git commit -m "Update image to ${{ needs.build-and-push.outputs.image-tag }}"
          git push

  notify:
    needs: [build-and-push, update-manifest]
    runs-on: ubuntu-latest
    if: always()
    steps:
      - name: Notify Slack
        uses: slackapi/slack-github-action@v1
        with:
          payload: |
            {
              "text": "Deployment ${{ needs.update-manifest.result }}",
              "blocks": [
                {
                  "type": "section",
                  "text": {
                    "type": "mrkdwn",
                    "text": "*${{ github.repository }}* deployment to production: ${{ needs.update-manifest.result }}\nImage: `${{ needs.build-and-push.outputs.image-tag }}`"
                  }
                }
              ]
            }
        env:
          SLACK_WEBHOOK_URL: ${{ secrets.SLACK_WEBHOOK_URL }}
```

## 출력 형식

```
🚀 CD 파이프라인 생성 완료

플랫폼: ArgoCD + GitHub Actions

생성된 파일:
- argocd/application.yaml
- argocd/applicationset.yaml
- k8s/rollout.yaml
- .github/workflows/cd.yml

배포 전략: Canary
단계: 10% → 25% → 50% → 75% → 100%
분석: 성공률 ≥95%, p99 지연시간 <500ms

GitOps 구조:
┌──────────┐    ┌──────────┐    ┌──────────┐
│  GitHub  │───▶│  ArgoCD  │───▶│   K8s    │
│  (Code)  │    │  (Sync)  │    │(Deploy)  │
└──────────┘    └──────────┘    └──────────┘
      │               │               │
      ▼               ▼               ▼
   CI Build      Auto Sync       Health Check

롤백 정책:
- 자동 롤백: 분석 실패 시
- 수동 롤백: kubectl argo rollouts undo

다음 단계:
1. ArgoCD 설치 및 설정
2. GitHub Secrets 구성
3. 모니터링 대시보드 연동
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/argocd/*.yaml",
        "command": "kubectl apply --dry-run=client -f"
      }
    ],
    "OnSkillComplete": [
      {
        "command": "scripts/validate-deployment.sh"
      }
    ]
  }
}
```

## 관련 명령어

- `/devops-ci` - CI 파이프라인
- `/devops-k8s` - Kubernetes 배포
- `/devops-monitoring` - 모니터링 설정
