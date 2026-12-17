# LifeOS Deploy & Release Policy (T-P0-02)

This runbook pins the deploy/release matrix enforced by the workflow path
filters (`.github/workflows/release.yml`, `.github/workflows/backend-ci.yml`)
and the offline classifier `scripts/release/classify_changes.sh`. It never
lists secret values — secret/env keys are referenced by name only.

## 1. Change-path → pipeline matrix

| Changed paths | Client release (`release.yml`) | Backend CI (`backend-ci.yml`) | Coolify backend deploy |
|---|---|---|---|
| `client/**`, `packages/**`, root `pubspec.yaml`/`pubspec.lock` | **Triggers** (SemVer computed from merged PRs; still honors `[skip release]` and `workflow_dispatch` batching) | No | **No** |
| `backend/**`, `docker-compose.yml`, `infra/**`, `deploy/**` | No | **Triggers** (Rust fmt/clippy/sqlx/tests; never builds Flutter) | **Yes — only after green checks** |
| `docs/**`, `**/*.md` (and untracked `RESEARCH.md`, `PLAN.md`, `SCREEN_RESEARCH.md`, `TASKS.md`) | No | No | No |
| Mixed client + backend PR | Client release per policy | Backend CI | Backend deploy + batched client release coordinated |

Verify a change set offline before opening a PR:

```bash
git diff --name-only origin/main...HEAD | bash scripts/release/classify_changes.sh
```

`RELEASE=yes` means the merged PR will be picked up by the path-filtered
release workflow; `BACKEND_CI=yes` means the backend workflow will run.

How this maps to the workflows:

- `release.yml` triggers on `push` to `main` **only** for `client/**`,
  `packages/**`, `pubspec.yaml`, `pubspec.lock`, plus explicit
  `workflow_dispatch` (with a `skip_release` input for dry version checks).
  Phase-based SemVer, `[skip release]`, pubspec/tag sync and the PR #83
  build-number fix (Flutter build number preserved; no `agvtool`
  `increment_build_number`) are unchanged.
- `backend-ci.yml` triggers on `push`/`pull_request` only for `backend/**`,
  `docker-compose.yml`, `infra/**`, `deploy/**` (and its own workflow file),
  plus `workflow_dispatch`. It runs `cargo fmt --check`,
  `cargo clippy --all-targets --all-features -- -D warnings`,
  `cargo sqlx prepare --check --workspace`, and `cargo llvm-cov nextest`.
  It contains no Flutter steps.

## 2. Coolify backend auto-deploy guard (operator step)

**Repository-side status (done):** the path gating above keeps docs-only and
client-only merges from producing backend-path changes; the classifier and
`test_release_tooling.sh` assert the filters on every PR.

**Coolify console status (requires founder/ops access):** the `lifeos-backend`
application currently auto-deploys from a GitHub webhook on every `main` push.
No Coolify API token/console session is available in this workspace, so the
webhook change must be performed by the founder/ops with the procedure below
(do not paste webhook secrets or tokens into docs/PRs):

1. Open Coolify → project → `lifeos-backend` → **Webhooks / Auto Deploy**.
2. Recommended: disable automatic "Deploy on push" for `lifeos-backend` and
   deploy explicitly after a `Backend CI` run is green for the merged commit
   (Coolify **Deploy** button or a protected workflow using a Coolify API
   token stored as a GitHub secret — key name e.g. `COOLIFY_API_TOKEN`, never
   committed). This guarantees client-only/docs merges cannot deploy the
   backend.
3. Acceptable fallback if Coolify cannot filter by path: keep the webhook
   disabled and use manual deploy-after-merge; do **not** rely on Coolify's
   own path ignore unless it is verified with a docs-only and a client-only
   merge.
4. Repeat the same check for the standalone apps (`lifeos-laya`,
   `lifeos-searxng`, `lifeos-litellm`) so only `infra/**`,
   `docker-compose.yml`, `deploy/**` or explicit operator action can redeploy
   them.
5. Record the resulting state (auto-deploy on/off, who changed it, date) in
   the PR/ticket. Never record token values.

**Verification (after the operator change):**

- Merge/observe a docs-only PR → GitHub Actions: no `Release` run, no
  `Backend CI` run; Coolify deployments list: no new `lifeos-backend`
  deployment.
- Observe a client-only PR → `Client` CI runs; after merge `Release` runs
  (unless `[skip release]`), `Backend CI` does not; Coolify: no backend
  deployment.
- Observe a backend PR → `Backend CI` runs (no Flutter); after merge Coolify
  deploys only after green checks and `/health/ready` returns 200.

## 3. Docs handling

- `RESEARCH.md`, `PLAN.md`, `SCREEN_RESEARCH.md`, `TASKS.md` stay local and
  untracked until the founder explicitly asks to commit them.
- If committed later, they go in a docs-only PR (`docs/**` or `*.md`), which
  triggers neither `release.yml` nor `backend-ci.yml` (asserted by
  `scripts/release/test_release_tooling.sh`).
- Do not push docs-only changes to `main` while the old unconditional release
  workflow is still active; land T-P0-01 first.

## 4. Release/deploy batching & rollback quick reference

- **Client releases:** batched per founder-approved cadence (pilot/Wave 1–2,
  then subsequent waves); use `workflow_dispatch` with `skip_release=true`
  for version dry-runs or `[skip release]` on release commits. Build number
  stays the Flutter/CI run number (PR #83 fix).
- **Backend deploys:** only for backend-path PRs after `Backend CI` is green
  and post-deploy `/health/ready` returns 200; verify apalis workers and
  memory stability; no secret logging.
- **Rollback:** backend — redeploy the previous image tag in Coolify or
  revert the merge commit and redeploy; client — previous GitHub Release tag
  / TestFlight build remains available; additive migrations are written to be
  backwards-compatible (no destructive down-migration in a hotfix).
