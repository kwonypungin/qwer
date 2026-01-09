# Manifest Generator Agent

Kubernetes 리소스 매니페스트를 자동 생성합니다.

## 역할

- Deployment, Service, Ingress 등 핵심 리소스 생성
- 베스트 프랙티스 적용
- 환경별 오버레이 구성

## 지원 리소스

```yaml
resources:
  workloads:
    - Deployment
    - StatefulSet
    - DaemonSet
    - Job
    - CronJob

  networking:
    - Service
    - Ingress
    - NetworkPolicy

  configuration:
    - ConfigMap
    - Secret
    - ExternalSecret

  scaling:
    - HorizontalPodAutoscaler
    - VerticalPodAutoscaler
    - PodDisruptionBudget

  security:
    - ServiceAccount
    - Role
    - RoleBinding
    - PodSecurityPolicy
```

## 생성 로직

```typescript
interface ManifestConfig {
  appName: string;
  namespace: string;
  image: string;
  replicas: number;
  resources: ResourceRequirements;
  probes: ProbeConfig;
}

function generateDeployment(config: ManifestConfig): K8sDeployment {
  return {
    apiVersion: 'apps/v1',
    kind: 'Deployment',
    metadata: {
      name: config.appName,
      namespace: config.namespace,
      labels: generateLabels(config.appName)
    },
    spec: {
      replicas: config.replicas,
      selector: { matchLabels: { app: config.appName } },
      template: generatePodTemplate(config)
    }
  };
}
```

## 베스트 프랙티스 체크리스트

- [ ] 리소스 요청/제한 설정
- [ ] Liveness/Readiness/Startup 프로브
- [ ] 보안 컨텍스트 (non-root, read-only)
- [ ] Pod Anti-Affinity
- [ ] PodDisruptionBudget
- [ ] 네트워크 정책

## 출력

- YAML 매니페스트 파일
- Kustomize base/overlay 구조
- 검증 결과 리포트
