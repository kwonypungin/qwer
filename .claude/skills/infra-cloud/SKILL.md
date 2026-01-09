---
name: infra-cloud
description: "클라우드 인프라 설계. AWS, GCP, Azure 리소스 설계, 비용 최적화, 고가용성. Use for cloud infrastructure. Keywords: aws, gcp, azure, cloud, infrastructure, architecture."
---

# Cloud Infrastructure Design

클라우드 인프라를 설계하고 구축합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: architecture-designer
    trigger: 아키텍처 설계 시
    role: 클라우드 아키텍처 설계

  - name: cost-optimizer
    trigger: 비용 최적화 시
    role: 리소스 비용 분석 및 최적화

  - name: security-advisor
    trigger: 보안 설계 시
    role: 클라우드 보안 모범 사례 적용
```

## AWS 아키텍처 패턴

```yaml
# templates/aws-three-tier.yaml
AWSTemplateFormatVersion: '2010-09-09'
Description: Three-tier web application architecture

Parameters:
  Environment:
    Type: String
    AllowedValues: [dev, staging, prod]
  VpcCidr:
    Type: String
    Default: '10.0.0.0/16'

Resources:
  # VPC
  VPC:
    Type: AWS::EC2::VPC
    Properties:
      CidrBlock: !Ref VpcCidr
      EnableDnsHostnames: true
      EnableDnsSupport: true
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-vpc'

  # Public Subnets (2 AZs)
  PublicSubnet1:
    Type: AWS::EC2::Subnet
    Properties:
      VpcId: !Ref VPC
      CidrBlock: '10.0.1.0/24'
      AvailabilityZone: !Select [0, !GetAZs '']
      MapPublicIpOnLaunch: true
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-public-1'

  PublicSubnet2:
    Type: AWS::EC2::Subnet
    Properties:
      VpcId: !Ref VPC
      CidrBlock: '10.0.2.0/24'
      AvailabilityZone: !Select [1, !GetAZs '']
      MapPublicIpOnLaunch: true
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-public-2'

  # Private Subnets (Application Tier)
  PrivateSubnet1:
    Type: AWS::EC2::Subnet
    Properties:
      VpcId: !Ref VPC
      CidrBlock: '10.0.11.0/24'
      AvailabilityZone: !Select [0, !GetAZs '']
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-private-1'

  PrivateSubnet2:
    Type: AWS::EC2::Subnet
    Properties:
      VpcId: !Ref VPC
      CidrBlock: '10.0.12.0/24'
      AvailabilityZone: !Select [1, !GetAZs '']
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-private-2'

  # Database Subnets
  DBSubnet1:
    Type: AWS::EC2::Subnet
    Properties:
      VpcId: !Ref VPC
      CidrBlock: '10.0.21.0/24'
      AvailabilityZone: !Select [0, !GetAZs '']
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-db-1'

  DBSubnet2:
    Type: AWS::EC2::Subnet
    Properties:
      VpcId: !Ref VPC
      CidrBlock: '10.0.22.0/24'
      AvailabilityZone: !Select [1, !GetAZs '']
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-db-2'

  # Application Load Balancer
  ALB:
    Type: AWS::ElasticLoadBalancingV2::LoadBalancer
    Properties:
      Name: !Sub '${Environment}-alb'
      Scheme: internet-facing
      SecurityGroups:
        - !Ref ALBSecurityGroup
      Subnets:
        - !Ref PublicSubnet1
        - !Ref PublicSubnet2
      Tags:
        - Key: Environment
          Value: !Ref Environment

  # ECS Cluster
  ECSCluster:
    Type: AWS::ECS::Cluster
    Properties:
      ClusterName: !Sub '${Environment}-cluster'
      CapacityProviders:
        - FARGATE
        - FARGATE_SPOT
      DefaultCapacityProviderStrategy:
        - CapacityProvider: FARGATE
          Weight: 1
        - CapacityProvider: FARGATE_SPOT
          Weight: 4

  # RDS
  DBSubnetGroup:
    Type: AWS::RDS::DBSubnetGroup
    Properties:
      DBSubnetGroupDescription: Database subnet group
      SubnetIds:
        - !Ref DBSubnet1
        - !Ref DBSubnet2

  RDSInstance:
    Type: AWS::RDS::DBInstance
    Properties:
      DBInstanceIdentifier: !Sub '${Environment}-db'
      DBInstanceClass: db.t3.medium
      Engine: postgres
      EngineVersion: '15'
      AllocatedStorage: 100
      StorageType: gp3
      MultiAZ: !If [IsProd, true, false]
      DBSubnetGroupName: !Ref DBSubnetGroup
      VPCSecurityGroups:
        - !Ref DBSecurityGroup
      BackupRetentionPeriod: !If [IsProd, 30, 7]
      DeletionProtection: !If [IsProd, true, false]

  # ElastiCache
  ElastiCacheCluster:
    Type: AWS::ElastiCache::ReplicationGroup
    Properties:
      ReplicationGroupDescription: Redis cluster
      ReplicationGroupId: !Sub '${Environment}-redis'
      Engine: redis
      EngineVersion: '7.0'
      CacheNodeType: cache.t3.medium
      NumNodeGroups: 1
      ReplicasPerNodeGroup: !If [IsProd, 2, 1]
      AutomaticFailoverEnabled: !If [IsProd, true, false]
      CacheSubnetGroupName: !Ref CacheSubnetGroup
      SecurityGroupIds:
        - !Ref CacheSecurityGroup

Conditions:
  IsProd: !Equals [!Ref Environment, 'prod']
```

## 비용 최적화 가이드

```typescript
// src/infra/cost-analysis.ts
interface ResourceCost {
  service: string;
  resource: string;
  monthlyCost: number;
  recommendations: string[];
}

interface CostReport {
  totalMonthlyCost: number;
  breakdown: ResourceCost[];
  savingsOpportunities: string[];
  estimatedSavings: number;
}

export const costOptimizationRecommendations = {
  compute: [
    {
      pattern: 'Dev/Test workloads',
      recommendation: 'Use Spot instances or Preemptible VMs',
      savingsPercent: 60,
    },
    {
      pattern: 'Predictable workloads',
      recommendation: 'Reserved Instances (1-3 year)',
      savingsPercent: 40,
    },
    {
      pattern: 'Variable workloads',
      recommendation: 'Savings Plans + Auto Scaling',
      savingsPercent: 30,
    },
    {
      pattern: 'Containerized apps',
      recommendation: 'Fargate Spot + Graviton',
      savingsPercent: 50,
    },
  ],

  storage: [
    {
      pattern: 'Infrequent access',
      recommendation: 'S3 Intelligent-Tiering',
      savingsPercent: 40,
    },
    {
      pattern: 'Archive data',
      recommendation: 'S3 Glacier Deep Archive',
      savingsPercent: 90,
    },
    {
      pattern: 'EBS volumes',
      recommendation: 'gp3 instead of gp2',
      savingsPercent: 20,
    },
  ],

  database: [
    {
      pattern: 'Dev/Test databases',
      recommendation: 'Aurora Serverless v2',
      savingsPercent: 50,
    },
    {
      pattern: 'Read-heavy workloads',
      recommendation: 'Read Replicas + ElastiCache',
      savingsPercent: 30,
    },
    {
      pattern: 'Production databases',
      recommendation: 'Reserved instances',
      savingsPercent: 40,
    },
  ],

  network: [
    {
      pattern: 'Cross-region traffic',
      recommendation: 'CloudFront CDN',
      savingsPercent: 50,
    },
    {
      pattern: 'NAT Gateway',
      recommendation: 'NAT Instance for dev/test',
      savingsPercent: 80,
    },
  ],
};

export function generateCostReport(resources: any[]): CostReport {
  // 비용 분석 로직
  return {
    totalMonthlyCost: 0,
    breakdown: [],
    savingsOpportunities: [],
    estimatedSavings: 0,
  };
}
```

## 고가용성 체크리스트

```yaml
highAvailabilityChecklist:
  compute:
    - id: ha-compute-1
      description: "Multi-AZ deployment"
      required: true
    - id: ha-compute-2
      description: "Auto Scaling configured"
      required: true
    - id: ha-compute-3
      description: "Health checks enabled"
      required: true

  database:
    - id: ha-db-1
      description: "Multi-AZ RDS"
      required: true
    - id: ha-db-2
      description: "Automated backups"
      required: true
    - id: ha-db-3
      description: "Read replicas for read scaling"
      required: false

  networking:
    - id: ha-net-1
      description: "Load balancer in multiple AZs"
      required: true
    - id: ha-net-2
      description: "VPC with multiple AZs"
      required: true
    - id: ha-net-3
      description: "Route 53 health checks"
      required: true

  storage:
    - id: ha-storage-1
      description: "S3 cross-region replication"
      required: false
    - id: ha-storage-2
      description: "EBS snapshots automated"
      required: true

  disaster_recovery:
    - id: dr-1
      description: "Backup region configured"
      required: true
    - id: dr-2
      description: "RTO/RPO defined"
      required: true
    - id: dr-3
      description: "DR runbook documented"
      required: true
```

## 출력 형식

```
☁️ 클라우드 인프라 설계 완료

클라우드: AWS
리전: ap-northeast-2 (서울)
환경: production

아키텍처:
┌─────────────────────────────────────┐
│           Route 53 DNS              │
└───────────────┬─────────────────────┘
                │
┌───────────────▼─────────────────────┐
│        CloudFront (CDN)             │
└───────────────┬─────────────────────┘
                │
┌───────────────▼─────────────────────┐
│     Application Load Balancer       │
│       (Multi-AZ: 2 AZs)             │
└───────────────┬─────────────────────┘
                │
┌───────────────▼─────────────────────┐
│      ECS Fargate Cluster            │
│    (Auto Scaling: 2-10 tasks)       │
└───────────────┬─────────────────────┘
                │
┌───────────────▼─────────────────────┐
│  RDS PostgreSQL (Multi-AZ)          │
│  ElastiCache Redis (Cluster)        │
└─────────────────────────────────────┘

비용 예상 (월):
├── Compute: $450
├── Database: $320
├── Network: $80
├── Storage: $50
└── Total: $900

최적화 권장:
- Fargate Spot 사용 시 $180 절감
- Reserved Instance 시 $120 절감
- 예상 절감액: $300/월 (33%)
```

## 관련 명령어

- `/devops-terraform` - IaC
- `/devops-k8s` - Kubernetes
- `/security-compliance` - 컴플라이언스
