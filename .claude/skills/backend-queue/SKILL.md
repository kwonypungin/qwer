---
name: backend-queue
description: "메시지 큐 및 작업 처리. BullMQ, RabbitMQ, 비동기 작업, 재시도 로직. Use for job queue implementation. Keywords: queue, bullmq, rabbitmq, job, worker, async."
---

# Message Queue & Job Processing

비동기 작업 처리를 위한 메시지 큐를 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: queue-designer
    trigger: 큐 설계 시
    role: 큐 토폴로지 및 구조 설계

  - name: worker-builder
    trigger: 워커 생성 시
    role: 작업 처리 워커 구현

  - name: retry-strategist
    trigger: 재시도 설계 시
    role: 실패 처리 및 재시도 전략
```

## BullMQ 설정

```typescript
// src/queues/index.ts
import { Queue, Worker, Job, QueueEvents } from 'bullmq';
import Redis from 'ioredis';
import { logger } from '../utils/logger';

// Redis 연결
const connection = new Redis(process.env.REDIS_URL!, {
  maxRetriesPerRequest: null,
});

// 큐 기본 옵션
const defaultQueueOptions = {
  connection,
  defaultJobOptions: {
    attempts: 3,
    backoff: {
      type: 'exponential',
      delay: 1000,
    },
    removeOnComplete: {
      age: 24 * 3600, // 24시간 후 삭제
      count: 1000,
    },
    removeOnFail: {
      age: 7 * 24 * 3600, // 7일 후 삭제
    },
  },
};

// 큐 정의
export const emailQueue = new Queue('email', defaultQueueOptions);
export const notificationQueue = new Queue('notification', defaultQueueOptions);
export const reportQueue = new Queue('report', {
  ...defaultQueueOptions,
  defaultJobOptions: {
    ...defaultQueueOptions.defaultJobOptions,
    attempts: 5,
    timeout: 300000, // 5분
  },
});

// 큐 이벤트 리스너
const queueEvents = new QueueEvents('email', { connection });

queueEvents.on('completed', ({ jobId, returnvalue }) => {
  logger.info(`Job ${jobId} completed with result: ${returnvalue}`);
});

queueEvents.on('failed', ({ jobId, failedReason }) => {
  logger.error(`Job ${jobId} failed with reason: ${failedReason}`);
});
```

## 작업 타입 정의

```typescript
// src/queues/types.ts
export interface EmailJobData {
  to: string | string[];
  subject: string;
  template: string;
  context: Record<string, any>;
  attachments?: Array<{
    filename: string;
    content: Buffer | string;
  }>;
}

export interface NotificationJobData {
  userId: string;
  type: 'push' | 'sms' | 'in-app';
  title: string;
  body: string;
  data?: Record<string, any>;
}

export interface ReportJobData {
  userId: string;
  reportType: 'daily' | 'weekly' | 'monthly';
  dateRange: {
    start: Date;
    end: Date;
  };
  format: 'pdf' | 'excel' | 'csv';
}

// 작업 결과 타입
export interface JobResult<T> {
  success: boolean;
  data?: T;
  error?: string;
}
```

## 워커 구현

```typescript
// src/workers/email.worker.ts
import { Worker, Job } from 'bullmq';
import { EmailJobData, JobResult } from '../queues/types';
import { emailService } from '../services/email.service';
import { logger } from '../utils/logger';

const worker = new Worker<EmailJobData, JobResult<void>>(
  'email',
  async (job: Job<EmailJobData>) => {
    const { to, subject, template, context, attachments } = job.data;

    logger.info(`Processing email job ${job.id}`, { to, subject });

    try {
      // 진행 상태 업데이트
      await job.updateProgress(10);

      // 템플릿 렌더링
      const html = await emailService.renderTemplate(template, context);
      await job.updateProgress(30);

      // 이메일 발송
      const recipients = Array.isArray(to) ? to : [to];

      for (let i = 0; i < recipients.length; i++) {
        await emailService.send({
          to: recipients[i],
          subject,
          html,
          attachments,
        });

        await job.updateProgress(30 + ((i + 1) / recipients.length) * 70);
      }

      logger.info(`Email job ${job.id} completed`);

      return { success: true };
    } catch (error) {
      logger.error(`Email job ${job.id} failed`, error);
      throw error;
    }
  },
  {
    connection,
    concurrency: 5,
    limiter: {
      max: 100,
      duration: 60000, // 분당 100개 제한
    },
  }
);

// 이벤트 핸들러
worker.on('completed', (job) => {
  logger.info(`Worker completed job ${job.id}`);
});

worker.on('failed', (job, err) => {
  logger.error(`Worker failed job ${job?.id}`, err);
});

worker.on('error', (err) => {
  logger.error('Worker error', err);
});

export { worker as emailWorker };
```

## 작업 스케줄링

```typescript
// src/queues/scheduler.ts
import { Queue } from 'bullmq';
import { reportQueue } from './index';

// 반복 작업 스케줄링
export async function setupScheduledJobs() {
  // 매일 오전 6시 일일 리포트
  await reportQueue.add(
    'daily-report',
    {
      reportType: 'daily',
      dateRange: {
        start: new Date(Date.now() - 24 * 60 * 60 * 1000),
        end: new Date(),
      },
      format: 'pdf',
    },
    {
      repeat: {
        pattern: '0 6 * * *', // Cron 표현식
        tz: 'Asia/Seoul',
      },
      jobId: 'scheduled-daily-report',
    }
  );

  // 매주 월요일 오전 9시 주간 리포트
  await reportQueue.add(
    'weekly-report',
    {
      reportType: 'weekly',
      format: 'excel',
    },
    {
      repeat: {
        pattern: '0 9 * * 1',
        tz: 'Asia/Seoul',
      },
      jobId: 'scheduled-weekly-report',
    }
  );

  console.log('Scheduled jobs configured');
}

// 지연된 작업 추가
export async function scheduleDelayedJob<T>(
  queue: Queue,
  name: string,
  data: T,
  delayMs: number
) {
  return queue.add(name, data, {
    delay: delayMs,
    attempts: 3,
    backoff: {
      type: 'exponential',
      delay: 2000,
    },
  });
}

// 우선순위 작업 추가
export async function addPriorityJob<T>(
  queue: Queue,
  name: string,
  data: T,
  priority: number = 0  // 낮을수록 높은 우선순위
) {
  return queue.add(name, data, {
    priority,
  });
}
```

## 작업 관리 API

```typescript
// src/controllers/jobs.controller.ts
import { Request, Response } from 'express';
import { emailQueue, notificationQueue, reportQueue } from '../queues';

export class JobsController {
  // 작업 추가
  async addJob(req: Request, res: Response) {
    const { queue, name, data, options } = req.body;

    const queues: Record<string, any> = {
      email: emailQueue,
      notification: notificationQueue,
      report: reportQueue,
    };

    const targetQueue = queues[queue];
    if (!targetQueue) {
      return res.status(400).json({ error: 'Invalid queue' });
    }

    const job = await targetQueue.add(name, data, options);

    res.status(201).json({
      jobId: job.id,
      name: job.name,
      status: await job.getState(),
    });
  }

  // 작업 상태 조회
  async getJob(req: Request, res: Response) {
    const { queue, jobId } = req.params;

    const queues: Record<string, any> = {
      email: emailQueue,
      notification: notificationQueue,
      report: reportQueue,
    };

    const targetQueue = queues[queue];
    if (!targetQueue) {
      return res.status(400).json({ error: 'Invalid queue' });
    }

    const job = await targetQueue.getJob(jobId);
    if (!job) {
      return res.status(404).json({ error: 'Job not found' });
    }

    res.json({
      id: job.id,
      name: job.name,
      data: job.data,
      status: await job.getState(),
      progress: job.progress,
      attemptsMade: job.attemptsMade,
      failedReason: job.failedReason,
      processedOn: job.processedOn,
      finishedOn: job.finishedOn,
    });
  }

  // 큐 통계
  async getQueueStats(req: Request, res: Response) {
    const { queue } = req.params;

    const queues: Record<string, any> = {
      email: emailQueue,
      notification: notificationQueue,
      report: reportQueue,
    };

    const targetQueue = queues[queue];
    if (!targetQueue) {
      return res.status(400).json({ error: 'Invalid queue' });
    }

    const [waiting, active, completed, failed, delayed] = await Promise.all([
      targetQueue.getWaitingCount(),
      targetQueue.getActiveCount(),
      targetQueue.getCompletedCount(),
      targetQueue.getFailedCount(),
      targetQueue.getDelayedCount(),
    ]);

    res.json({
      queue,
      counts: { waiting, active, completed, failed, delayed },
    });
  }

  // 작업 재시도
  async retryJob(req: Request, res: Response) {
    const { queue, jobId } = req.params;

    const queues: Record<string, any> = {
      email: emailQueue,
      notification: notificationQueue,
      report: reportQueue,
    };

    const targetQueue = queues[queue];
    const job = await targetQueue.getJob(jobId);

    if (!job) {
      return res.status(404).json({ error: 'Job not found' });
    }

    await job.retry();
    res.json({ message: 'Job retried', status: await job.getState() });
  }
}
```

## 출력 형식

```
📬 메시지 큐 설정 완료

큐:
├── email (동시성: 5, 분당 100개 제한)
├── notification (동시성: 10)
└── report (타임아웃: 5분, 재시도: 5회)

워커:
├── emailWorker
├── notificationWorker
└── reportWorker

스케줄 작업:
├── daily-report (매일 06:00)
└── weekly-report (매주 월 09:00)

재시도 전략:
- 최대 시도: 3회
- 지수 백오프: 1초 시작
- 실패 작업 보관: 7일

API 엔드포인트:
POST   /api/jobs           - 작업 추가
GET    /api/jobs/:queue/:id - 작업 조회
POST   /api/jobs/:queue/:id/retry - 재시도
GET    /api/queues/:queue/stats - 통계

모니터링:
- BullMQ Dashboard
- Redis 메트릭
```

## 관련 명령어

- `/backend-api` - API 개발
- `/devops-monitoring` - 모니터링
- `/data-pipeline` - 데이터 파이프라인
