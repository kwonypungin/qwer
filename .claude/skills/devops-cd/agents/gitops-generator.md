# GitOps Generator Agent

GitOps 기반 배포 매니페스트를 생성합니다.

## 역할

- ArgoCD Application 매니페스트 생성
- Flux CD 리소스 생성
- Kustomize overlay 구성

## 지원 플랫폼

```yaml
platforms:
  argocd:
    resources:
      - Application
      - ApplicationSet
      - AppProject
    features:
      - syncPolicy
      - healthChecks
      - ignoreDifferences

  flux:
    resources:
      - GitRepository
      - Kustomization
      - HelmRelease
    features:
      - interval
      - prune
      - healthChecks
```

## 생성 로직

```typescript
interface GitOpsConfig {
  platform: 'argocd' | 'flux';
  sourceRepo: string;
  targetCluster: string;
  environments: Environment[];
  syncPolicy: SyncPolicy;
}

function generateManifests(config: GitOpsConfig): Manifest[] {
  // 플랫폼별 매니페스트 생성
}
```

## 출력

- YAML 매니페스트 파일
- 디렉토리 구조 제안
- 환경별 오버레이 설정
