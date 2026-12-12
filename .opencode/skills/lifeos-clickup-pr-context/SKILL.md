---
name: lifeos-clickup-pr-context
description: >-
  Fetch the ClickUp task and PRD pages behind a LifeOS pull request without
  the ClickUp MCP — for CI bots (GitHub App + OpenCode) and any environment
  where only the ClickUp REST API is reachable. Use when reviewing a LifeOS
  PR, resolving the task a PR implements, or reading the PRD status of a
  feature.
---

# LifeOS ClickUp PR context

Resolve the ClickUp work behind a LifeOS PR using the REST API. This replaces the local `shelvo-clickup` MCP server, which does not exist inside CI.

## Credentials

The API key comes from the environment variable `CLICKUP_API_KEY` (repo/organization secret). The team id is fixed:

```text
CLICKUP_TEAM_ID = 1200450000009634
```

Send the key as the raw `Authorization` header value. Never print it, never embed it in a URL, command string, or review body.

## 1. Find the task ids for a PR

Sources, in order:

1. The PR body: any `https://app.clickup.com/t/1200450000009634/{id}` link.
2. The branch name: LifeOS branches follow the task id — `TASK-001-monorepo-bootstrap`, `TASK-103A-daily-highlight-api`; the id is the leading `TASK-[0-9]{3}[A-Z]?` token.
3. The PR title's `[TASK-XXX]` prefix, if present.

## 2. Fetch the task and its full spec

```text
GET https://api.clickup.com/api/v2/task/{taskId}?custom_task_ids=true&team_id=1200450000009634&include_markdown_description=true
Authorization: {CLICKUP_API_KEY}
```

- `custom_task_ids=true` is required because LifeOS task URLs use ids like `123tp5xghcu` under the `/t/{team_id}/` path.
- The response contains `name`, `status`, `description`/`markdown_description`, `custom_fields` (Task ID, Layer, Spec Docs, Depends On, Golden Tests Required, PR URL), `dependencies`, and `list` (`List`, id `1200450000123192`).
- The Markdown description carries the **entire verbatim Doc 08 task section** (Allowed PR Scope, Source References, Full Implementation Context, Acceptance Criteria) plus the **Doc 08 §4 Global Non-Negotiable Rules** and the **live ClickUp PRD page links**. That description is the review contract.

## 3. Fetch the PRD (ClickUp Docs, API v3)

The PRD is one document with 8 numbered pages (Docs 01–08):

```text
Doc id: 123tp5x4ed2-915
```

```text
GET https://api.clickup.com/api/v3/workspaces/1200450000009634/docs/123tp5x4ed2-915/pages
Authorization: {CLICKUP_API_KEY}
```

```text
GET https://api.clickup.com/api/v3/workspaces/1200450000009634/docs/123tp5x4ed2-915/pages/{page_id}
Authorization: {CLICKUP_API_KEY}
```

Page ids (uploaded verbatim from `/Users/mubtikr/Work/lifeos/docs`):

- `01 — UX/UI Design System, Color Schema & Cross-Platform Screens` → `123tp5x4ed2-3195`
- `02 — Core Modules Spec: Identity, Time/Focus/Blocking & Spiritual/Relational` → `123tp5x4ed2-3235`
- `03 — Core Modules Spec: Automated Finance, Health/Habits, Knowledge & Integrations` → `123tp5x4ed2-3255`
- `04 — AI Engine (Laya System 1 + OpenCode Go), Cross-Module Logic & Notification Matrix` → `123tp5x4ed2-3275`
- `05 — Master PRD & Prioritized Agent Execution Backlog (Source of Truth)` → `123tp5x4ed2-3295`
- `06 — Engineering Constitution, Best-Practice Rules & Private iOS Distribution Guide` → `123tp5x4ed2-3315`
- `07 — Spec-Kit Contracts, API & Schema Baseline, Test Fixtures & PR Reviewer Rubric` → `123tp5x4ed2-3335`
- `08 — ClickUp Board Setup & Full Agent-Ready Task Specifications` → `123tp5x4ed2-3355`

The same content lives in the repo at `/docs/*.docx` — read those directly when the repo is checked out (CI always has the repo; the REST fetch is the fallback for page-level references).

## 4. Use the context in a review

- Treat the task's `Acceptance Criteria (Given / When / Then)` as the review contract, alongside the `/docs` governance rules (Doc 06 constitution, Doc 01 §8, Doc 07 §5 rubric).
- Quote the task by URL: `https://app.clickup.com/t/{taskId}`.
- The governance rules live in the repo (`/docs/*.docx`, and the reviewer contract `.opencode/skills/pr-review.md`) — ClickUp supplies the what, the docs supply the how-it-must-be-built.
