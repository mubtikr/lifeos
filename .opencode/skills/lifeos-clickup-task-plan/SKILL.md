---
name: lifeos-clickup-task-plan
description: >-
  Plan a LifeOS ClickUp task end to end: read the task spec from ClickUp (or
  the verbatim Doc 08 copy), read the PRD pages it references, verify the
  task against the codebase with explore subagents, and produce a complete
  implementation plan so the feature is ready for
  lifeos-clickup-task-implement. Use when the user shares an
  app.clickup.com task URL and asks to plan it, or asks "plan this LifeOS
  task". To implement a planned task use lifeos-clickup-task-implement
  instead.
---

# LifeOS ClickUp task plan

Turn a ClickUp task into a complete, justified implementation plan without asking
the user anything. The ClickUp task description is the WHAT — it already embeds
the verbatim Doc 08 task section (Allowed PR Scope, Source References, Full
Implementation Context, Acceptance Criteria) plus the Doc 08 §4 Global
Non-Negotiable Rules and live PRD page links. `/docs` is the HOW: Doc 06
Engineering Constitution, Doc 01 §8 (10 UI/UX Laws), Doc 07 §5 (PR Reviewer
Rubric). The codebase is the reality both are verified against.

Never print a ClickUp key, a GitHub token, or a password.

## Input

A ClickUp task URL: `https://app.clickup.com/t/1200450000009634/{id}`. If the
user gave only an id, treat it as `{id}` under team `1200450000009634`.

## Autonomous decision rule

When planning would ask the user something, answer it yourself. Order of
authority:

1. **ClickUp** — the task description and the PRD pages are the contract. If
   they answer the question, that answer wins.
2. **`/docs`** — Doc 06, Doc 01 §8, Doc 07 §5 decide how it must be built.
3. **Codebase** — when both are silent, how the code actually works decides.
   Read the file before relying on it; do not answer from memory.

Record each decision in the plan with one sentence of why. A decision that
cannot cite the task, `/docs`, or a specific file is flagged in the Completion
Report.

## Sequence

### 1. Preflight

- `git status --porcelain` empty and `git branch --show-current` is the
  default branch. If not, stop — the implement phase creates the task branch.
- The task's ClickUp status must be `Spec Ready` or `In Progress (Agent)`.

### 2. Read the ClickUp work

Use the `shelvo-clickup` MCP (never `fincart-clickup` or other profiles):

- `shelvo-clickup_getTaskById` for the task: name, status, description,
  custom fields, dependencies, comments.
- The description already carries the full verbatim spec. Follow its **Live
  ClickUp PRD Pages** links with `shelvo-clickup_readDocument` (doc
  `123tp5x4ed2-915`) for every Doc it references — locally the same content
  is in `/docs/*.docx`.

Produce a **task brief** and keep it in context: goal, the exact Allowed PR
Scope paths, each acceptance criterion quoted verbatim, the Doc 08 §4 Global
Non-Negotiable Rules, explicit non-goals (anything outside Allowed PR Scope),
and the ClickUp URL + PRD page URLs for every source.

### 3. Verify the brief against the codebase (subagents)

Dispatch parallel `explore` subagents — one per area the task touches — each
with a self-contained prompt: the acceptance lines for that area, and the
instruction to report, per line, which files/modules exist today, what they
currently do, and which tests cover them. Merge their findings. Every claim
that survives becomes codebase evidence; every claim the code contradicts is
corrected in the brief before planning continues (note the correction in the
Completion Report).

Also dispatch one `explore` agent for the governance surfaces the task may
hit: the `client/packages/lifeos_ui` primitives and `packages/design-tokens`
in play, existing empty/loading/error patterns, and the touched workspaces'
test/lint/typecheck commands.

### 4. Write the plan

Produce a written plan (`.opencode/tmp/TASK-XXX-plan.md`) covering:

- **Branch:** `TASK-XXX-short-name` off the default branch.
- **File map:** exact file path(s) for every change, all inside the Allowed
  PR Scope. Anything adjacent the story implies goes to follow-ups, not this
  PR.
- **Verify, don't assume.** Every file, module, table, or endpoint the plan
  names is re-opened and read. A plan line whose codebase anchor was not
  read is not allowed.
- **Tests first (Doc 06).** Every behavioural change maps to the test that
  will fail against the pre-change behaviour. Every Given/When/Then
  acceptance criterion maps to a named test.
- **UI surfaces (Doc 01 §8 + Doc 09 Guard 1).** Every new/changed screen lists the
  `LifeOSTokens` and existing primitives it reuses, its 5 states (Loading
  shimmer, Empty, Populated, Offline, Error) with exact copy, and its
  3-variant Golden Test plan (Dark EN, Light EN, Dark RTL AR). The plan MUST
  be authored with the `ui-ux-pro-max` skill loaded (`.opencode/skills/ui-ux-pro-max/`).
- **Device verification plan (Doc 09 Guard 2).** Every UI task's plan names the
  Genymotion Android device (adb, `127.0.0.1:6555`) as the iteration target and
  lists the iOS (Simulator/device) and macOS verification steps that gate the PR.
- **Schema changes (Doc 06 / Doc 07 §2).** Written as expand → backfill →
  switch → contract with sqlx migration steps; `NUMERIC(18,4)` +
  `rust_decimal::Decimal` for money; `user_id` tenancy on every table.
- **Justify everything.** Each decision cites the task, a `/docs` rule, or
  concrete codebase evidence — not taste. No invention: reuse existing
  helpers; a fork needs a justification note.

### 5. Completion report

Report: task id + ClickUp URL, branch name, PRD pages used, decisions taken
autonomously with their justification (flagging any that cite no source),
the plan file path, the file map (no size cap — plan for completeness, never
trim scope or tests to fit a diff budget; Doc 09 v3.4), the ordered test
plan, and the command to start implementation
(`lifeos-clickup-task-implement`).
