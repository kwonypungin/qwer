---
name: mcp-slack
description: "Slack MCP 통합. 메시지 전송, 채널 관리, 알림, 봇 상호작용, 워크플로우 자동화. Use for Slack integration. Keywords: slack, message, channel, notification, bot, webhook."
---

# Slack MCP Integration

Slack과 연동하여 메시지 전송 및 워크플로우를 자동화합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: message-sender
    trigger: 메시지 전송 시
    role: 채널/DM 메시지 발송

  - name: notification-manager
    trigger: 알림 관리 시
    role: 알림 설정 및 스케줄링

  - name: workflow-automator
    trigger: 자동화 시
    role: Slack 워크플로우 실행
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "slack": {
      "command": "npx",
      "args": ["-y", "@anthropic/slack-mcp"],
      "env": {
        "SLACK_BOT_TOKEN": "${SLACK_BOT_TOKEN}",
        "SLACK_APP_TOKEN": "${SLACK_APP_TOKEN}"
      }
    }
  }
}
```

## Slack 작업

```typescript
// src/slack/operations.ts
interface SlackMessage {
  channel: string;
  text?: string;
  blocks?: Block[];
  attachments?: Attachment[];
  threadTs?: string;
  replyBroadcast?: boolean;
}

interface Block {
  type: 'section' | 'divider' | 'header' | 'context' | 'actions' | 'image';
  text?: TextObject;
  accessory?: Accessory;
  elements?: Element[];
}

interface TextObject {
  type: 'plain_text' | 'mrkdwn';
  text: string;
  emoji?: boolean;
}

// MCP 도구 매핑
const slackTools = {
  // 메시지
  postMessage: (message: SlackMessage) => ({
    tool: 'slack_post_message',
    args: message
  }),

  updateMessage: (channel: string, ts: string, message: Partial<SlackMessage>) => ({
    tool: 'slack_update_message',
    args: { channel, ts, ...message }
  }),

  deleteMessage: (channel: string, ts: string) => ({
    tool: 'slack_delete_message',
    args: { channel, ts }
  }),

  // 리액션
  addReaction: (channel: string, ts: string, emoji: string) => ({
    tool: 'slack_add_reaction',
    args: { channel, ts, emoji }
  }),

  // 채널
  listChannels: () => ({
    tool: 'slack_list_channels',
    args: {}
  }),

  getChannelHistory: (channel: string, limit?: number) => ({
    tool: 'slack_get_channel_history',
    args: { channel, limit }
  }),

  // 사용자
  listUsers: () => ({
    tool: 'slack_list_users',
    args: {}
  }),

  getUserInfo: (userId: string) => ({
    tool: 'slack_get_user_info',
    args: { userId }
  }),

  // 파일
  uploadFile: (channels: string[], file: Buffer, filename: string, title?: string) => ({
    tool: 'slack_upload_file',
    args: { channels, file, filename, title }
  })
};
```

## 메시지 템플릿

```typescript
// src/slack/templates.ts

// 배포 알림
function deploymentNotification(data: {
  project: string;
  version: string;
  environment: string;
  status: 'started' | 'success' | 'failed';
  url?: string;
  author?: string;
}): Block[] {
  const statusEmoji = {
    started: ':rocket:',
    success: ':white_check_mark:',
    failed: ':x:'
  };

  const statusColor = {
    started: '#3498db',
    success: '#2ecc71',
    failed: '#e74c3c'
  };

  return [
    {
      type: 'header',
      text: {
        type: 'plain_text',
        text: `${statusEmoji[data.status]} Deployment ${data.status.toUpperCase()}`,
        emoji: true
      }
    },
    {
      type: 'section',
      fields: [
        { type: 'mrkdwn', text: `*Project:*\n${data.project}` },
        { type: 'mrkdwn', text: `*Version:*\n${data.version}` },
        { type: 'mrkdwn', text: `*Environment:*\n${data.environment}` },
        { type: 'mrkdwn', text: `*Author:*\n${data.author || 'CI/CD'}` }
      ]
    },
    ...(data.url ? [{
      type: 'actions' as const,
      elements: [{
        type: 'button',
        text: { type: 'plain_text' as const, text: 'View Deployment' },
        url: data.url
      }]
    }] : [])
  ];
}

// PR 알림
function prNotification(data: {
  repo: string;
  prNumber: number;
  title: string;
  author: string;
  action: 'opened' | 'merged' | 'closed' | 'review_requested';
  url: string;
}): Block[] {
  const actionText = {
    opened: 'New PR opened',
    merged: 'PR merged',
    closed: 'PR closed',
    review_requested: 'Review requested'
  };

  return [
    {
      type: 'section',
      text: {
        type: 'mrkdwn',
        text: `*${actionText[data.action]}*\n<${data.url}|#${data.prNumber}: ${data.title}>`
      },
      accessory: {
        type: 'button',
        text: { type: 'plain_text', text: 'View PR' },
        url: data.url
      }
    },
    {
      type: 'context',
      elements: [
        { type: 'mrkdwn', text: `*Repo:* ${data.repo}` },
        { type: 'mrkdwn', text: `*Author:* ${data.author}` }
      ]
    }
  ];
}

// CI 결과 알림
function ciResultNotification(data: {
  repo: string;
  branch: string;
  commit: string;
  status: 'success' | 'failure';
  jobs: { name: string; status: string; duration: string }[];
  url: string;
}): Block[] {
  const emoji = data.status === 'success' ? ':white_check_mark:' : ':x:';

  return [
    {
      type: 'header',
      text: {
        type: 'plain_text',
        text: `${emoji} CI ${data.status === 'success' ? 'Passed' : 'Failed'}`,
        emoji: true
      }
    },
    {
      type: 'section',
      text: {
        type: 'mrkdwn',
        text: `*${data.repo}* - \`${data.branch}\`\nCommit: \`${data.commit.slice(0, 7)}\``
      }
    },
    {
      type: 'section',
      text: {
        type: 'mrkdwn',
        text: data.jobs.map(j =>
          `${j.status === 'success' ? ':white_check_mark:' : ':x:'} ${j.name} (${j.duration})`
        ).join('\n')
      }
    },
    {
      type: 'actions',
      elements: [{
        type: 'button',
        text: { type: 'plain_text', text: 'View Details' },
        url: data.url
      }]
    }
  ];
}

// 에러 알림
function errorAlert(data: {
  service: string;
  error: string;
  stack?: string;
  severity: 'low' | 'medium' | 'high' | 'critical';
  timestamp: Date;
}): Block[] {
  const severityEmoji = {
    low: ':information_source:',
    medium: ':warning:',
    high: ':rotating_light:',
    critical: ':fire:'
  };

  return [
    {
      type: 'header',
      text: {
        type: 'plain_text',
        text: `${severityEmoji[data.severity]} ${data.severity.toUpperCase()} Alert`,
        emoji: true
      }
    },
    {
      type: 'section',
      text: {
        type: 'mrkdwn',
        text: `*Service:* ${data.service}\n*Error:* ${data.error}`
      }
    },
    ...(data.stack ? [{
      type: 'section' as const,
      text: {
        type: 'mrkdwn' as const,
        text: `\`\`\`${data.stack.slice(0, 500)}\`\`\``
      }
    }] : []),
    {
      type: 'context',
      elements: [
        { type: 'mrkdwn', text: `*Time:* ${data.timestamp.toISOString()}` }
      ]
    }
  ];
}
```

## 워크플로우 자동화

```typescript
// src/slack/workflows.ts

// 개발 워크플로우 알림
const devWorkflowNotifications = {
  // 코드 리뷰 요청
  requestReview: async (
    channel: string,
    reviewer: string,
    prUrl: string,
    prTitle: string
  ) => {
    // MCP slack_post_message 호출
  },

  // 일일 스탠드업 리마인더
  standupReminder: async (channel: string) => {
    const blocks: Block[] = [
      {
        type: 'section',
        text: {
          type: 'mrkdwn',
          text: ':sunrise: *Daily Standup Time!*\n\nPlease share:\n• What did you do yesterday?\n• What will you do today?\n• Any blockers?'
        }
      }
    ];
    // MCP 호출
  },

  // 주간 리포트
  weeklyReport: async (channel: string, stats: any) => {
    // 주간 통계 메시지 전송
  }
};
```

## 출력 형식

```
💬 Slack 메시지 전송 완료

채널: #deployments
메시지 타입: 배포 알림

전송된 메시지:
┌────────────────────────────────────────┐
│ 🚀 Deployment SUCCESS                  │
├────────────────────────────────────────┤
│ Project: my-api                        │
│ Version: v2.3.1                        │
│ Environment: production                │
│ Author: @developer                     │
│                                        │
│ [View Deployment]                      │
└────────────────────────────────────────┘

전송 정보:
├── 타임스탬프: 1704123456.000100
├── 채널 ID: C0123456789
└── 상태: 전송 완료

관련 알림:
- #dev-team: PR 머지 알림 전송됨
- @reviewer: 리뷰 요청 DM 전송됨
```

## 관련 명령어

- `/devops-monitoring` - 모니터링
- `/mcp-github` - GitHub 연동
- `/workflow-notification` - 알림 워크플로우
