---
name: lifeos-task-pr-review
description: >-
  Review a LifeOS feature or task pull request against its ClickUp task and
  the repo's /docs governance rules (Doc 06 Engineering Constitution, Doc 01
  Section 8's 10 UI/UX Laws, Doc 07 Section 5's 6-point PR Reviewer Rubric),
  then report merge blockers for task mismatches, constitution violations,
  and security. Use when the user asks to review a LifeOS PR, check ClickUp
  tasks on a PR, or add review comments or request changes on GitHub for
  mubtikr/lifeos.
---

# LifeOS task PR review

Review the PR against its ClickUp task and the repo's `/docs` governance rules. Do not post GitHub comments until the user asks. When they ask, post inline comments on the lines that are wrong. Use `REQUEST_CHANGES` only when they say to request changes.

Never print a ClickUp key, a GitHub token, or a password.

## Local review mode (no PR)

When another skill calls this one for a **local review**, there is no PR and nothing is posted:

- The review target is the working tree diff — `git diff <merge-base>...HEAD` plus uncommitted changes — not a PR head.
- Do not run `gh`. Do not create or post comments, reviews, or approvals anywhere.
- Skip the PR-specific Sequence steps (1, 6, 7). Take the ClickUp task(s) the caller names instead of collecting them from a PR body, then run the "Check the diff in this order" step as written.
- The findings are the deliverable: write each in the Comment shape (path, the line the comment would attach to, body naming the task or docs rule) to the report file the caller gives you, or `.opencode/tmp/local-review-findings.md` when none was given. Keep scratch files inside the repository, for example `.opencode/tmp/`.

## Sequence

1. Open the repo that owns the PR. Read the PR title, body, base, head, and file list with `gh pr view <number> --json title,body,baseRefName,headRefName,files` and `gh pr diff <number>`. Do not check out the head unless the user asked. If checkout would overwrite local work, stop and ask.
2. Collect every ClickUp URL in the PR body. Also open tasks the PR text or those tasks name when the diff actually implements them. Fetch the ClickUp context with [lifeos-clickup-pr-context](../lifeos-clickup-pr-context/SKILL.md).
3. Read the governance rules from the repo `/docs` when reviewing locally (CI reads the ClickUp PRD pages via the context skill):
   - Doc 06 — Engineering Constitution (`/docs/06 — Engineering Constitution, Best-Practice Rules & Private iOS Distribution Guide.docx`)
   - Doc 01 §8 — the 10 UI/UX Laws
   - Doc 07 §5 — the 6-point PR Reviewer Validation Rubric
   The task description (fetched via the context skill) already embeds the Doc 08 §4 Global Non-Negotiable Rules.
4. Check the diff in this order:
   - **Task match.** An acceptance line the PR implements must behave as written. The PR must stay inside the task's `Allowed PR Scope`.
   - **Scope & integrity (Doc 07 §5.1, amended by Doc 09 v3.4).** Touches only Allowed-PR-Scope paths; zero unrelated refactors. **No line-count cap** — PR length is unlimited; never cut code, features, or tests to shrink a diff.
   - **Rust & DB discipline (Doc 06 / Doc 07 §5.2).** `#![forbid(unsafe_code)]`, zero `.unwrap()`/`.expect()`/`panic!()` outside tests, `rust_decimal::Decimal` + `NUMERIC(18,4)` on finance, `user_id` filter on every SQL query, offline `.sqlx` metadata updated, Testcontainers integration test present.
   - **Flutter UI/UX compliance (Doc 01 §8 / Doc 07 §5.3).** Zero hardcoded hex colors/spacing (uses `LifeOSTokens`), all 5 states implemented (Loading shimmer, Empty, Populated, Offline, Error), directional RTL widgets (`EdgeInsetsDirectional`), `RepaintBoundary` on timers/rings, Home screen <= 4 top-level cards, 3-variant Golden Screenshots attached (Obsidian Dark EN, Warm Paper Light EN, Obsidian Dark RTL AR).
   - **Security & privacy (Doc 07 §5.4).** Zero secrets (gitleaks), PII redaction verified before any outbound System 2 or web search call, zero raw audio persisted on sensory tasks, approval-gated writes on Calendar Supervisor & MCP write tools.
   - **Functional verification (Doc 07 §5.5).** Every Given / When / Then acceptance criterion has a matching automated test asserting real behavior (no mocked-away assertions or skipped tests).
   - **Zero-slop check (Doc 07 §5.6).** Zero TODO, FIXME, `unimplemented!()`, placeholder lorem ipsum, or fake hardcoded data returned by production endpoints.
   - **Execution guards (Doc 09).** UI PRs must evidence `ui-ux-pro-max` skill routing (`.opencode/skills/ui-ux-pro-max/`) — a UI PR without it blocks. UI PRs must verify on the Genymotion Android device **and** on iOS (Simulator/device) **and** on macOS — Android-only verification blocks. App icons/brand assets only via `scripts/generate-app-icons.sh` (`design/logo/lifeos-vector.svg`) — hand-placed icon PNGs block.
   - **Performance.** Extra queries, unbounded lists, per-row queries in list paths, work on the hot path.
   - **Screenshot evidence (Doc 09 v3.5).** For PRs touching UI or client↔server requests: the PR body must embed real device screenshots covering every claimed scenario (Android/iOS/macOS, success + failure variants, before/after for fixes) and captures of the actual network requests/responses. Screenshots committed into the repo, or missing/incomplete evidence, are blocking findings.
   - **Blast radius.** Callers, sessions, and routes the change turns off or opens; backward compatibility of public API shapes.
5. Tell the user the blockers first. A blocker is a missed acceptance line, a governance violation, or a security hole. Do not block work the PR leaves on another task. Do not block a nit.
6. Stop. Wait for the user to say which items to post, and whether they are comments or a request for changes.
7. Post only those items, on the changed lines, using the GitHub steps below. Then list what landed.

## What blocks

Block:

- The changed code does an acceptance line wrong. Name the task and the line.
- The change violates a `/docs` governance rule without a justified note.
- The change lets a caller do something the task forbids, leaves a route open that the task says to check, or reads another user's data.

Do not block:

- A later task the PR says it does not include. Empty buttons for an action that belongs to that later task are not a blocker. Showing the action to the wrong person is.
- A finding the user says a paired PR removes. Read that PR and confirm the code removes it before dropping the finding.
- Style, redundant indexes, and errors that do not change access.

## ClickUp

Read `~/.config/opencode/opencode.json`. Use the `CLICKUP_API_KEY` inside the `mcp.shelvo-clickup` object (env var of the same name when running in CI). Do not use the other ClickUp profiles (`fincart-clickup`, `uploom-clickup`).

Task ids in `https://app.clickup.com/t/1200450000009634/{id}` need `team_id=1200450000009634`.

```text
GET https://api.clickup.com/api/v2/task/{id}?custom_task_ids=true&team_id=1200450000009634&include_markdown_description=true
Authorization: {CLICKUP_API_KEY}
```

Send the key as the raw `Authorization` value. Do not echo it. The PRD lives in ClickUp Docs (workspace `1200450000009634`, doc `123tp5x4ed2-915`); the same content is in the repo at `/docs/*.docx`.

## GitHub account

`gh` logged in as `mubtikr` owns `mubtikr/lifeos`, so normal `gh` calls work locally. In CI (GitHub App workflow), `GH_TOKEN` holds the app installation token — use it and do not expect `~/.git-credentials`. Reviews and comments are authored by whichever token is active (`mubtikr` locally, the reviewer App in CI). Say which identity posted.

## Comments and request changes

Post one review with `gh pr review <number> --request-changes --body "..."` or `--approve`, or the REST equivalent when line comments are needed:

```text
POST https://api.github.com/repos/{owner}/{repo}/pulls/{number}/reviews
```

```json
{
  "commit_id": "{head sha}",
  "event": "REQUEST_CHANGES",
  "body": "One sentence naming the blockers.",
  "comments": [
    {
      "path": "backend/crates/application/src/example.rs",
      "start_line": 10,
      "line": 14,
      "side": "RIGHT",
      "start_side": "RIGHT",
      "body": "See the comment shape below."
    }
  ]
}
```

`commit_id` is the PR head SHA. `line` is the line in the new file. Omit `start_line` for a single line.

GitHub only accepts a line that is inside a diff hunk, including context lines in that hunk. If the bad code is not in the hunk, attach the comment to the nearest changed line that causes it.

After `200`, `GET .../pulls/{number}/comments` and confirm each path and line. If the call fails, fix the line and send the review once more.

### Comment shape

Short. Say what the code does, the task rule, and the fix. Link the task as a ClickUp URL when the rule comes from ClickUp, and name the `/docs` rule when it comes from there. Put a one-line suggestion in a fence when the fix is a specific expression or SQL predicate.

```text
[TASK-002](https://app.clickup.com/t/123tp5xghcv): the seed migration must create the table with `NUMERIC(18,4)`.

`DECIMAL(10,2)` silently rounds EGP micro-amounts and breaks the Doc 07 §2 schema baseline. Use `NUMERIC(18,4)` and `rust_decimal::Decimal`.
```

Do not write a paragraph per finding. Do not restate the whole review in the review body.
