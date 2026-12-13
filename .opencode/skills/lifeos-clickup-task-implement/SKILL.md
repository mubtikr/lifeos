---
name: lifeos-clickup-task-implement
description: >-
  Implement a planned LifeOS task end to end: execute the plan file through
  every step until all acceptance criteria have passing tests, run a local
  lifeos-task-pr-review pass on the working tree, validate and fix the
  findings, then commit, push, and open the PR. Use when the user asks to
  implement a LifeOS ClickUp task, to "implement all steps", or to finish a
  planned task. For planning a ClickUp task first, use
  lifeos-clickup-task-plan.
---

# LifeOS ClickUp task implement

Implement the whole plan in one session — every step, not just one — then
review the result locally with the lifeos-task-pr-review criteria, fix what
the review proves right, and ship the branch as a detailed pull request
carrying the ClickUp task.

Never print a ClickUp key, a GitHub token, or a password.

## Input

One of:

- A ClickUp task URL: `https://app.clickup.com/t/1200450000009634/{id}`
- A plan file: `.opencode/tmp/TASK-XXX-plan.md`
- Nothing — then use the task the caller names.

Resolution: a URL maps to its plan file by searching `.opencode/tmp/TASK-*-plan.md`
for the task id. If no plan file matches, run
[lifeos-clickup-task-plan](../lifeos-clickup-task-plan/SKILL.md) first.

## Execution rules

- Steps run in the plan's order. Complete each step before the next.
- Tests before code wherever the plan says so (Doc 06); a behavioural change
  without its failing-then-passing test is not done.
- Every Given / When / Then acceptance criterion gets an automated test that
  asserts real behaviour (Doc 07 §5.5). Do not mock away assertions and do
  not skip tests.
- UI work follows Doc 01 §8 and Doc 09: **load the `ui-ux-pro-max` skill
  (`.opencode/skills/ui-ux-pro-max/`) before any UI work** — `LifeOSTokens`
  only, all 5 states with exact copy, directional RTL widgets,
  `RepaintBoundary` on timers/rings, and the 3-variant Golden Tests rendered
  and attached (Obsidian Dark EN, Warm Paper Light EN, Obsidian Dark RTL AR).
  Iterate on the Genymotion Android device (adb, `127.0.0.1:6555`), then
  verify the same screen/flow on iOS (Simulator/device) and macOS before
  opening the PR — Android-only verification does not ship. App icons and
  brand assets only via `scripts/generate-app-icons.sh`
  (`design/logo/lifeos-vector.svg`).
- Rust work follows Doc 06: `#![forbid(unsafe_code)]`, zero
  `.unwrap()`/`.expect()`/`panic!()` outside tests, `cargo clippy
  --all-targets -- -D warnings` clean, offline `sqlx prepare --check`
  metadata updated, `rust_decimal::Decimal` + `NUMERIC(18,4)` for finance,
  `user_id` tenancy in every query, RFC 7807 error envelopes.
- Zero TODO/FIXME/`unimplemented!()`/placeholder data in production paths
  (Doc 07 §5.6).
- Stay strictly inside the task's `Allowed PR Scope`. Anything adjacent the
  task implies is recorded as a follow-up, not implemented (Doc 07 §5.1).
- A genuine blocker stops the run and is reported with context. Do not
  silently skip failing tests.

## After implementation: local review

Run [lifeos-task-pr-review](../lifeos-task-pr-review/SKILL.md) in **local
review mode**. Tell the review skill exactly this:

- This is a **local review**. There is no PR. Do not run `gh`, do not open,
  approve, or post anything on GitHub, and publish no comments anywhere.
- The review target is the branch diff: `git diff <merge-base>...HEAD` plus
  uncommitted changes, where merge-base is with the default branch
  (`origin/main`).
- Run the review from its "Check the diff in this order" step onward. The
  task comes from the ClickUp work behind the plan — fetch it as the review
  skill says.
- Every finding is output in the review skill's Comment shape — file path,
  the line the comment would attach to, and a body naming the task or the
  `/docs` rule — written to `.opencode/tmp/local-review-findings.md`. That
  report is the review's "comments".

## Validate the findings

For each finding, in parallel where possible (`explore` subagents, one per
batch of independent files):

1. Re-read the cited file at the cited line and the task/`/docs` rule it
   names.
2. Verdict: **valid** (the code really violates the rule), **invalid**
   (misread, contradicts the task, or a nit the review skill says not to
   block on), or **already handled** (a paired change elsewhere in the diff
   covers it).
3. Drop invalid findings with a one-line reason each. Keep the valid ones.
   Never print the ClickUp key or any token.

## Fix, then ship

- Fix every valid finding. A fix that changes behaviour gets its test
  (Doc 06). A finding whose fix would add behaviour outside the Allowed PR
  Scope is recorded as a follow-up in the Completion Report, not
  implemented.
- Run the touched workspaces' test suites plus lint/typecheck until they
  pass: `cargo fmt --check`, `cargo clippy --all-targets -- -D warnings`,
  `cargo sqlx prepare --check`, Testcontainers suites, `flutter analyze
  --fatal-infos`, `flutter test` (incl. goldens), `gitleaks`, `cargo audit`.
- Commit: one commit, or logically split ones, with a message naming the
  task (`TASK-XXX: short title`); list the review items fixed in the body.
- Push: `git push -u origin HEAD`. Never force-push; never push to the
  default branch.

## Open the pull request

The run does not end at a push — it ends at a PR. Create it with
`gh pr create --base main --head <task-branch>`. Never use a token in a URL
or print one; the PR is authored by whichever `gh` identity is active.

Title: `[TASK-XXX] — Task Title` (exactly the ClickUp task name).

Body — detailed, not a stub:

```markdown
Implements https://app.clickup.com/t/1200450000009634/{id}

## What was done
One bullet per acceptance criterion: what the code now does, mapped to the
Given/When/Then lines.

## Spec sources
- ClickUp task (full spec in description): <task URL>
- PRD pages read: <ClickUp PRD page URLs from the task description>
- Governance: Doc 06, Doc 01 §8, Doc 07 §5 (repo /docs)

## Local review
Ran lifeos-task-pr-review on the working tree before opening this PR.
- Fixed: one line per finding fixed
- Dropped as invalid: one line per finding, with the reason

## Verification
- Suites run and their results (per workspace)
- lint / typecheck / build results
- Golden Tests attached (when the task touched UI)

## Constitution notes
- UI surfaces: empty/loading/error states shipped, screenshots attached
- Schema changes: migration steps (expand → backfill → switch → contract),
  or "none"
- Out of scope / follow-ups: anything recorded, with its reason
```

The ClickUp URLs in the body are the task attachment — ClickUp renders them
as live task references, and reviewers resolve the task from them.

## Completion report

Report: steps completed (all confirmed), test results, review findings —
valid → fixed, invalid → dropped with the reason — branch, commit sha, PR
URL, and any follow-ups recorded.

## Real-screenshot evidence (Doc 09 v3.5 — binding)

When the task touched UI or client↔server requests, the PR body MUST embed real
screenshots (as images, never committed to the repo) covering every scenario the
PR claims: success + every failure variant, on Android (Genymotion), iOS, and
macOS; plus captures of the actual network requests/responses (endpoint, status,
body). Include before/after pairs for bug fixes. The reviewer blocks UI/network
PRs without complete screenshot evidence.
