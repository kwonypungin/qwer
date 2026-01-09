---
name: mcp-github
description: "GitHub MCP 통합. 레포지토리 관리, PR/이슈 작업, Actions 워크플로우, 코드 리뷰. Use for GitHub operations. Keywords: github, repository, pr, issue, actions, review."
---

# GitHub MCP Integration

GitHub API를 통해 레포지토리와 상호작용합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: repo-manager
    trigger: 레포지토리 작업 시
    role: 레포지토리 생성/관리/설정

  - name: pr-handler
    trigger: PR 작업 시
    role: PR 생성/리뷰/머지

  - name: issue-tracker
    trigger: 이슈 작업 시
    role: 이슈 생성/관리/라벨링
```

## MCP 연결 설정

```json
{
  "mcpServers": {
    "github": {
      "command": "npx",
      "args": ["-y", "@anthropic/github-mcp"],
      "env": {
        "GITHUB_TOKEN": "${GITHUB_TOKEN}"
      }
    }
  }
}
```

## GitHub 작업

```typescript
// src/github/operations.ts
interface Repository {
  owner: string;
  name: string;
  fullName: string;
  description?: string;
  private: boolean;
  defaultBranch: string;
  language?: string;
  stars: number;
  forks: number;
}

interface PullRequest {
  number: number;
  title: string;
  body?: string;
  state: 'open' | 'closed' | 'merged';
  head: string;
  base: string;
  author: string;
  reviewers: string[];
  labels: string[];
  draft: boolean;
  mergeable?: boolean;
  createdAt: Date;
  updatedAt: Date;
}

interface Issue {
  number: number;
  title: string;
  body?: string;
  state: 'open' | 'closed';
  author: string;
  assignees: string[];
  labels: string[];
  milestone?: string;
  createdAt: Date;
  updatedAt: Date;
}

// MCP 도구 매핑
const githubTools = {
  // 레포지토리
  getRepo: (owner: string, repo: string) => ({
    tool: 'github_get_repo',
    args: { owner, repo }
  }),

  listRepos: (owner: string, type: 'all' | 'owner' | 'member' = 'all') => ({
    tool: 'github_list_repos',
    args: { owner, type }
  }),

  createRepo: (name: string, options: Partial<Repository>) => ({
    tool: 'github_create_repo',
    args: { name, ...options }
  }),

  // 브랜치
  listBranches: (owner: string, repo: string) => ({
    tool: 'github_list_branches',
    args: { owner, repo }
  }),

  createBranch: (owner: string, repo: string, branch: string, from: string) => ({
    tool: 'github_create_branch',
    args: { owner, repo, branch, from }
  }),

  // Pull Request
  createPR: (owner: string, repo: string, pr: Partial<PullRequest>) => ({
    tool: 'github_create_pr',
    args: { owner, repo, ...pr }
  }),

  getPR: (owner: string, repo: string, number: number) => ({
    tool: 'github_get_pr',
    args: { owner, repo, number }
  }),

  listPRs: (owner: string, repo: string, state: 'open' | 'closed' | 'all' = 'open') => ({
    tool: 'github_list_prs',
    args: { owner, repo, state }
  }),

  reviewPR: (owner: string, repo: string, number: number, review: PRReview) => ({
    tool: 'github_review_pr',
    args: { owner, repo, number, ...review }
  }),

  mergePR: (owner: string, repo: string, number: number, method: 'merge' | 'squash' | 'rebase' = 'squash') => ({
    tool: 'github_merge_pr',
    args: { owner, repo, number, method }
  }),

  // 이슈
  createIssue: (owner: string, repo: string, issue: Partial<Issue>) => ({
    tool: 'github_create_issue',
    args: { owner, repo, ...issue }
  }),

  listIssues: (owner: string, repo: string, state: 'open' | 'closed' | 'all' = 'open') => ({
    tool: 'github_list_issues',
    args: { owner, repo, state }
  }),

  commentIssue: (owner: string, repo: string, number: number, body: string) => ({
    tool: 'github_comment_issue',
    args: { owner, repo, number, body }
  }),

  // 파일 작업
  getContent: (owner: string, repo: string, path: string, ref?: string) => ({
    tool: 'github_get_content',
    args: { owner, repo, path, ref }
  }),

  createOrUpdateFile: (owner: string, repo: string, path: string, content: string, message: string, branch?: string) => ({
    tool: 'github_create_or_update_file',
    args: { owner, repo, path, content, message, branch }
  }),

  // Actions
  listWorkflows: (owner: string, repo: string) => ({
    tool: 'github_list_workflows',
    args: { owner, repo }
  }),

  triggerWorkflow: (owner: string, repo: string, workflowId: string, ref: string, inputs?: Record<string, string>) => ({
    tool: 'github_trigger_workflow',
    args: { owner, repo, workflowId, ref, inputs }
  }),

  getWorkflowRuns: (owner: string, repo: string, workflowId?: string) => ({
    tool: 'github_get_workflow_runs',
    args: { owner, repo, workflowId }
  })
};

interface PRReview {
  event: 'APPROVE' | 'REQUEST_CHANGES' | 'COMMENT';
  body?: string;
  comments?: PRReviewComment[];
}

interface PRReviewComment {
  path: string;
  line: number;
  body: string;
}
```

## PR 자동화

```typescript
// src/github/pr-automation.ts
interface PRTemplate {
  title: string;
  body: string;
  labels: string[];
  reviewers: string[];
}

// PR 템플릿 생성
function generatePRTemplate(
  type: 'feature' | 'bugfix' | 'hotfix' | 'refactor',
  changes: { files: string[]; summary: string }
): PRTemplate {
  const templates: Record<string, PRTemplate> = {
    feature: {
      title: `feat: ${changes.summary}`,
      body: `## Summary
${changes.summary}

## Changes
${changes.files.map(f => `- ${f}`).join('\n')}

## Testing
- [ ] Unit tests added
- [ ] Integration tests added
- [ ] Manual testing done

## Checklist
- [ ] Code follows style guidelines
- [ ] Documentation updated
- [ ] No breaking changes
`,
      labels: ['enhancement'],
      reviewers: []
    },
    bugfix: {
      title: `fix: ${changes.summary}`,
      body: `## Bug Description
${changes.summary}

## Root Cause
<!-- Explain the root cause -->

## Solution
<!-- Explain your solution -->

## Changes
${changes.files.map(f => `- ${f}`).join('\n')}

## Testing
- [ ] Bug is fixed
- [ ] No regression
`,
      labels: ['bug'],
      reviewers: []
    },
    hotfix: {
      title: `hotfix: ${changes.summary}`,
      body: `## 🚨 Hotfix

${changes.summary}

## Impact
<!-- Describe the impact -->

## Changes
${changes.files.map(f => `- ${f}`).join('\n')}

## Rollback Plan
<!-- If needed -->
`,
      labels: ['hotfix', 'urgent'],
      reviewers: []
    },
    refactor: {
      title: `refactor: ${changes.summary}`,
      body: `## Refactoring

${changes.summary}

## Motivation
<!-- Why this refactoring? -->

## Changes
${changes.files.map(f => `- ${f}`).join('\n')}

## No Behavior Change
- [ ] All existing tests pass
- [ ] No functional changes
`,
      labels: ['refactor'],
      reviewers: []
    }
  };

  return templates[type];
}

// 자동 리뷰어 할당
function assignReviewers(
  changedFiles: string[],
  codeowners: Record<string, string[]>
): string[] {
  const reviewers = new Set<string>();

  for (const file of changedFiles) {
    for (const [pattern, owners] of Object.entries(codeowners)) {
      if (matchPattern(file, pattern)) {
        owners.forEach(o => reviewers.add(o));
      }
    }
  }

  return Array.from(reviewers);
}

function matchPattern(file: string, pattern: string): boolean {
  // 간단한 glob 매칭
  const regex = new RegExp(
    pattern
      .replace(/\*\*/g, '.*')
      .replace(/\*/g, '[^/]*')
  );
  return regex.test(file);
}
```

## 이슈 관리

```typescript
// src/github/issue-management.ts
interface IssueTemplate {
  name: string;
  labels: string[];
  body: string;
}

const issueTemplates: Record<string, IssueTemplate> = {
  bug: {
    name: 'Bug Report',
    labels: ['bug', 'triage'],
    body: `## Bug Description
<!-- Clear description -->

## Steps to Reproduce
1.
2.
3.

## Expected Behavior
<!-- What should happen -->

## Actual Behavior
<!-- What actually happens -->

## Environment
- OS:
- Browser:
- Version:

## Screenshots
<!-- If applicable -->
`
  },
  feature: {
    name: 'Feature Request',
    labels: ['enhancement'],
    body: `## Feature Description
<!-- Describe the feature -->

## Use Case
<!-- Why is this needed? -->

## Proposed Solution
<!-- How should it work? -->

## Alternatives Considered
<!-- Other approaches -->

## Additional Context
<!-- Any other info -->
`
  }
};

// 이슈에서 태스크 추출
function extractTasksFromIssue(issueBody: string): string[] {
  const taskRegex = /- \[ \] (.+)/g;
  const tasks: string[] = [];
  let match;

  while ((match = taskRegex.exec(issueBody)) !== null) {
    tasks.push(match[1]);
  }

  return tasks;
}
```

## 출력 형식

```
🐙 GitHub 작업 완료

레포지토리: myorg/my-project
브랜치: feature/auth-system

PR 생성됨:
┌────────────────────────────────────────┐
│ #142: feat: Add user authentication    │
├────────────────────────────────────────┤
│ 상태: Open                             │
│ 베이스: main ← feature/auth-system     │
│ 변경: +1,245 / -89 (15 files)         │
│ 리뷰어: @senior-dev, @security-team    │
│ 라벨: enhancement, needs-review        │
└────────────────────────────────────────┘

CI 상태:
├── ✅ lint (passed)
├── ✅ test (passed)
├── 🔄 build (running)
└── ⏳ deploy-preview (pending)

관련 이슈:
- #98: User authentication required (linked)
- #105: Security audit for auth (mentioned)

다음 단계:
1. CI 완료 대기
2. 리뷰 요청 완료
3. 코멘트 대응 후 머지
```

## 관련 명령어

- `/util-pr` - PR 관리
- `/util-git` - Git 워크플로우
- `/devops-ci` - CI 파이프라인
