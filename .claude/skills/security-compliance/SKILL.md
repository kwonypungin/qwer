---
name: security-compliance
description: "보안 규정 준수. GDPR, SOC2, PCI-DSS, HIPAA 컴플라이언스 체크리스트 및 구현. Use for compliance requirements. Keywords: compliance, gdpr, soc2, pci, hipaa, audit."
---

# Security Compliance

보안 규정 준수 요구사항을 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: compliance-checker
    trigger: 컴플라이언스 검사 시
    role: 규정 준수 상태 점검

  - name: policy-generator
    trigger: 정책 생성 시
    role: 보안 정책 문서 생성

  - name: audit-preparer
    trigger: 감사 준비 시
    role: 감사 증적 수집 및 정리
```

## GDPR 체크리스트

```typescript
// src/compliance/gdpr.ts
interface GDPRChecklist {
  dataProcessing: {
    legalBasis: boolean;           // 처리 법적 근거
    purposeLimitation: boolean;    // 목적 제한
    dataMinimization: boolean;     // 최소 수집
    accuracyControl: boolean;      // 정확성 보장
    storageLimitation: boolean;    // 보관 기간 제한
    integrityConfidentiality: boolean; // 무결성/기밀성
  };
  userRights: {
    accessRight: boolean;          // 접근권
    rectificationRight: boolean;   // 정정권
    erasureRight: boolean;         // 삭제권 (잊힐 권리)
    portabilityRight: boolean;     // 이동권
    objectionRight: boolean;       // 반대권
    automatedDecisionRight: boolean; // 자동화 결정 관련 권리
  };
  security: {
    encryption: boolean;           // 암호화
    pseudonymization: boolean;     // 가명처리
    breachNotification: boolean;   // 침해 통지
    dpia: boolean;                 // 영향평가
  };
  documentation: {
    privacyPolicy: boolean;        // 개인정보처리방침
    processingRecords: boolean;    // 처리 기록
    consentRecords: boolean;       // 동의 기록
    dpaAgreements: boolean;        // DPA 계약
  };
}

export function checkGDPRCompliance(): GDPRChecklist {
  // 컴플라이언스 체크 로직
  return {
    dataProcessing: {
      legalBasis: true,
      purposeLimitation: true,
      dataMinimization: false, // 개선 필요
      accuracyControl: true,
      storageLimitation: true,
      integrityConfidentiality: true,
    },
    userRights: {
      accessRight: true,
      rectificationRight: true,
      erasureRight: true,
      portabilityRight: false, // 구현 필요
      objectionRight: true,
      automatedDecisionRight: true,
    },
    security: {
      encryption: true,
      pseudonymization: false, // 개선 필요
      breachNotification: true,
      dpia: true,
    },
    documentation: {
      privacyPolicy: true,
      processingRecords: true,
      consentRecords: true,
      dpaAgreements: true,
    },
  };
}
```

## 사용자 권리 구현

```typescript
// src/compliance/user-rights.ts
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

// 접근권 - 사용자 데이터 내보내기
export async function exportUserData(userId: string): Promise<object> {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    include: {
      profile: true,
      orders: true,
      preferences: true,
      activityLogs: {
        take: 1000,
        orderBy: { createdAt: 'desc' },
      },
    },
  });

  if (!user) throw new Error('User not found');

  // 민감 정보 제외
  const { password, ...exportData } = user;

  return {
    exportedAt: new Date().toISOString(),
    data: exportData,
  };
}

// 삭제권 - 사용자 데이터 삭제
export async function deleteUserData(
  userId: string,
  options: { hardDelete?: boolean; retainLegalData?: boolean } = {}
): Promise<void> {
  const { hardDelete = false, retainLegalData = true } = options;

  if (hardDelete) {
    // 완전 삭제 (법적 요구사항 확인 필요)
    await prisma.$transaction([
      prisma.activityLog.deleteMany({ where: { userId } }),
      prisma.preference.deleteMany({ where: { userId } }),
      prisma.profile.deleteMany({ where: { userId } }),
      prisma.user.delete({ where: { id: userId } }),
    ]);
  } else {
    // 소프트 삭제 + 익명화
    await prisma.user.update({
      where: { id: userId },
      data: {
        email: `deleted_${userId}@anonymized.local`,
        name: 'Deleted User',
        deletedAt: new Date(),
        profile: {
          update: {
            avatar: null,
            bio: null,
            phone: null,
          },
        },
      },
    });

    // 법적 보관 데이터 유지 (결제 기록 등)
    if (!retainLegalData) {
      await prisma.order.updateMany({
        where: { userId },
        data: { anonymized: true },
      });
    }
  }

  // 감사 로그
  await prisma.auditLog.create({
    data: {
      action: 'USER_DATA_DELETED',
      targetId: userId,
      metadata: { hardDelete, retainLegalData },
    },
  });
}

// 이동권 - 데이터 포맷 변환
export async function portUserData(
  userId: string,
  format: 'json' | 'csv' | 'xml'
): Promise<string> {
  const data = await exportUserData(userId);

  switch (format) {
    case 'json':
      return JSON.stringify(data, null, 2);
    case 'csv':
      return convertToCSV(data);
    case 'xml':
      return convertToXML(data);
    default:
      throw new Error(`Unsupported format: ${format}`);
  }
}

function convertToCSV(data: object): string {
  // CSV 변환 로직
  return '';
}

function convertToXML(data: object): string {
  // XML 변환 로직
  return '';
}
```

## 감사 로깅

```typescript
// src/compliance/audit-log.ts
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

interface AuditEvent {
  action: string;
  actor: {
    id: string;
    type: 'user' | 'system' | 'admin';
    ip?: string;
  };
  target?: {
    type: string;
    id: string;
  };
  metadata?: Record<string, any>;
  timestamp: Date;
}

export async function logAuditEvent(event: Omit<AuditEvent, 'timestamp'>): Promise<void> {
  await prisma.auditLog.create({
    data: {
      action: event.action,
      actorId: event.actor.id,
      actorType: event.actor.type,
      actorIp: event.actor.ip,
      targetType: event.target?.type,
      targetId: event.target?.id,
      metadata: event.metadata,
      timestamp: new Date(),
    },
  });
}

// 감사 로그 조회 (규제 기관 요청 대응)
export async function queryAuditLogs(params: {
  startDate: Date;
  endDate: Date;
  actions?: string[];
  actorId?: string;
  targetId?: string;
  limit?: number;
}): Promise<AuditEvent[]> {
  const { startDate, endDate, actions, actorId, targetId, limit = 1000 } = params;

  const logs = await prisma.auditLog.findMany({
    where: {
      timestamp: { gte: startDate, lte: endDate },
      ...(actions && { action: { in: actions } }),
      ...(actorId && { actorId }),
      ...(targetId && { targetId }),
    },
    orderBy: { timestamp: 'desc' },
    take: limit,
  });

  return logs.map((log) => ({
    action: log.action,
    actor: {
      id: log.actorId,
      type: log.actorType as 'user' | 'system' | 'admin',
      ip: log.actorIp ?? undefined,
    },
    target: log.targetType
      ? { type: log.targetType, id: log.targetId! }
      : undefined,
    metadata: log.metadata as Record<string, any>,
    timestamp: log.timestamp,
  }));
}

// 미들웨어로 자동 로깅
export function auditMiddleware(req: any, res: any, next: any) {
  const originalJson = res.json;

  res.json = function (data: any) {
    // 민감한 액션 로깅
    const sensitiveActions = ['POST', 'PUT', 'PATCH', 'DELETE'];

    if (sensitiveActions.includes(req.method)) {
      logAuditEvent({
        action: `${req.method} ${req.path}`,
        actor: {
          id: req.user?.id || 'anonymous',
          type: req.user?.role === 'admin' ? 'admin' : 'user',
          ip: req.ip,
        },
        target: req.params.id
          ? { type: req.baseUrl.split('/').pop() || 'unknown', id: req.params.id }
          : undefined,
        metadata: {
          statusCode: res.statusCode,
          userAgent: req.headers['user-agent'],
        },
      }).catch(console.error);
    }

    return originalJson.call(this, data);
  };

  next();
}
```

## SOC2 컨트롤

```yaml
# templates/soc2-controls.yaml
trustServiceCriteria:
  security:
    CC1:
      name: "Control Environment"
      controls:
        - id: CC1.1
          description: "보안 정책 문서화"
          evidence: "docs/security-policy.md"
          status: implemented
        - id: CC1.2
          description: "보안 교육 프로그램"
          evidence: "training/security-awareness"
          status: implemented

    CC6:
      name: "Logical and Physical Access Controls"
      controls:
        - id: CC6.1
          description: "접근 제어 정책"
          evidence: "src/middleware/auth.ts"
          status: implemented
        - id: CC6.2
          description: "MFA 구현"
          evidence: "src/auth/mfa.ts"
          status: implemented
        - id: CC6.3
          description: "권한 검토 프로세스"
          evidence: "docs/access-review.md"
          status: partial

  availability:
    A1:
      name: "System Availability"
      controls:
        - id: A1.1
          description: "가용성 모니터링"
          evidence: "monitoring/dashboards"
          status: implemented
        - id: A1.2
          description: "재해 복구 계획"
          evidence: "docs/disaster-recovery.md"
          status: implemented

  confidentiality:
    C1:
      name: "Data Confidentiality"
      controls:
        - id: C1.1
          description: "데이터 암호화"
          evidence: "src/utils/encryption.ts"
          status: implemented
        - id: C1.2
          description: "데이터 분류"
          evidence: "docs/data-classification.md"
          status: implemented
```

## 출력 형식

```
🔒 컴플라이언스 검사 완료

대상: GDPR, SOC2

GDPR 준수율: 85%
├── 데이터 처리: ✅ 5/6 (83%)
├── 사용자 권리: ✅ 5/6 (83%)
├── 보안 조치: ⚠️ 3/4 (75%)
└── 문서화: ✅ 4/4 (100%)

개선 필요 항목:
1. [P1] 데이터 이동권 구현 (portabilityRight)
2. [P2] 가명처리 적용 (pseudonymization)
3. [P2] 데이터 최소화 검토 (dataMinimization)

SOC2 컨트롤:
├── Security (CC): 8/10 구현
├── Availability (A): 5/5 구현
└── Confidentiality (C): 4/4 구현

감사 준비 상태:
✅ 감사 로그 활성화
✅ 접근 기록 보관 (90일)
✅ 정책 문서 최신화

다음 감사: 2024-Q2
```

## 관련 명령어

- `/security-auth` - 인증/인가 구현
- `/security-scan` - 보안 스캔
- `/doc-runbook` - 운영 런북
