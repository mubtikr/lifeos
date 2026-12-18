# LifeOS Deployment Runbook — Coolify v4 (reason-first)

Aligned with **Doc 06 §6** (Cost-Optimized Production Infrastructure, ~$17/mo) and the **Doc 07 §1** monorepo contract. Execute as **DEP-001** (ClickUp, tag `ops`) after TASK-001 (monorepo + CI), TASK-002 (schema) and TASK-003 (auth + WebSocket) merge.

## Guard 0 — Reason before you deploy (mandatory, takes precedence over everything below)

The setup agent (or founder) **MUST reason about the actual environment before creating anything**. The layout in §1 is the *default proposal from Doc 06 §6* — not a script to follow blindly. In order:

1. **Inspect the live state** (Coolify MCP `shelvo-coolify`): `get_infrastructure_overview` (version, servers, capacity, existing projects), `search_resources` (name collisions, reusable databases), `list_unhealthy_resources`. Locally: `docker --version`, free disk/RAM, whether the target is a local machine or a VPS.
2. **Decide the layout from evidence**, recording each decision and why:
   - One server or several? Which server hosts what, given RAM (Doc 06: Rust ~35 MB leaves >6 GB for Postgres + local Qwen3 + Whisper + LiveKit on one CX33).
   - Data layer as one compose resource (`data-stack.yml`) or separate Coolify databases? (Compose = fewer resources + one private network; separate = Coolify-native backup/upgrade UI. Decide by what the live Coolify exposes.)
   - Domains/DNS: what exists, what must be created; TLS via Coolify proxy.
   - Anything reusable from the existing "Shared" project (a Postgres with pgvector already there?) — reuse over duplication.
3. **Execute** the decided layout (Coolify UI or MCP `create_*` tools — destructive actions need explicit confirmation).
4. **Verify** — the acceptance list in §5. Anything that fails → fix or re-decide, never leave a half-green board.

If reality diverges from this file (different provider, existing DB, different proxy, no Hetzner), **the live evidence wins** — update this runbook in the same PR as the deployment.

## 1. Default layout proposal (validate against reality per Guard 0)

**Deployed reality (2026-12-18):** production runs as **ONE dockercompose application resource** — `lifeos-backend` in the Coolify project **LifeOS** (server `localhost`, `169.58.77.72`), deploying this repo's `docker-compose.yml` with `COMPOSE_PROFILES=smoke` (postgres + valkey + the api build), domain `https://api.lifeos.raqemi.com` routed to the `api` service via `docker_compose_domains`, auto-deploy on `main`. Side services in the same project: `lifeos-laya`, `lifeos-litellm`, `lifeos-searxng` (shared Docker network). Standalone `lifeos-db` (PostgreSQL) and `lifeos-cache` (Redis) also exist in the project but are not used by the backend stack, which owns its compose `postgres` + `valkey`. Object storage = **Garage** (Shared project, `https://s3.raqemi.com`) — used via its public S3 API. Nightly backups = Coolify scheduled task `lifeos-nightly-backup` on `lifeos-backend` running `deploy/backup-postgres.sh` inside the `postgres` compose container → encrypted `daily/<yyyy-mm-dd>/lifeos-<stamp>.sql.gz.enc` in Garage (§6). The split layout below remains the reference for when the backend moves to a dedicated server.

One server, one Coolify project (**LifeOS** → `production`):

| # | Resource | Type | Source | Notes |
|---|----------|------|--------|-------|
| 1 | `lifeos-data` | **Docker Compose** service | `deploy/data-stack.yml` | PostgreSQL 16 + TimescaleDB + pgvector **and** Valkey in one resource; private-network only (no domain). Locally verified: both services go healthy; `CREATE EXTENSION vector/timescaledb` succeed (see DEP-001). |
| 2 | `lifeos-backend` | **Application** | Git `mubtikr/lifeos`, branch `main`, build pack `dockerfile`, dockerfile path `backend/Dockerfile` | Port `8080`; health checks `GET /health/live` (liveness) + `GET /health/ready` (readiness, verifies DB + Valkey). Domain: `api.<your-domain>`. Auto-deploy on `main` push (Coolify webhook). |
| 3 | `lifeos-laya` | **Application** | Git same repo, build pack `dockerfile`, dockerfile path `services/laya-service/Dockerfile` | Internal only (no domain) until TASK-405 exposes the War Room; backend reaches it over the shared network. |
| 4 | *(no resource)* | Backups = Coolify scheduled task | `lifeos-nightly-backup` on `lifeos-backend` → runs [`backup-postgres.sh`](./backup-postgres.sh) in the `postgres` compose container | Nightly encrypted `pg_dump` → **Garage** (S3-compatible, already deployed in the Shared project at `https://s3.raqemi.com`) — see §6. |

> TASK-001 creates `backend/Dockerfile` (multi-stage, <40 MB — Doc 06 Gate 7) and the real `docker-compose.yml` for local dev. This runbook only references them.

## 2. Environment variables (set in Coolify UI / env files — never in git)

Full template: [`deploy/lifeos.env.example`](./lifeos.env.example). Minimum to boot after TASK-003:

- `DATABASE_URL` — Coolify injects from the `lifeos-data` service (Postgres URL, SSL off on private network)
- `VALKEY_URL` — from the same compose service
- `LIFEOS_JWT_SECRET` / `ARGON2_PEPPER` — generate: `openssl rand -base64 48`
- `RUST_LOG=info`, `PORT=8080`

Later tasks append (each task's PR adds its own vars): APNs key + key id + team id (TASK-202), Resend/Brevo key (TASK-003 email), OpenCode Go / LiteLLM key (TASK-404), Brave/SearXNG (TASK-402A), Garage S3 keys (TASK-002 backups + photo storage), LiveKit (TASK-505A).

**Object storage (already live — nothing to deploy):** **Garage** v2.3.0 in the Coolify *Shared* project, S3 API at `https://s3.raqemi.com` (`web-`/`admin-s3.raqemi.com` for web/admin). Verified S3-compatible for LifeOS needs: signature v4, presigned URLs, multipart, all core endpoints, CORS, lifecycle expirations. Limitations baked into the design: no bucket versioning (→ dated backup prefixes), no server-side encryption (→ client-side encrypted dumps), no ACL/policies (→ Garage's own key-per-bucket permissions).

**AI defaults:** the System 2 gateway (TASK-404, LiteLLM → OpenCode Go) defaults to the free Go model **`subq-savant-1.4-free`** (`SYSTEM2_DEFAULT_MODEL` in `lifeos.env.example`); paid tier models remain opt-in overrides.

## 3. Deploy trigger from the agent pipeline

- Coolify application → **Webhook** tab → copy the deploy webhook URL.
- Store it as a GitHub secret `COOLIFY_DEPLOY_WEBHOOK` (name only — value lives in GitHub/Coolify, never in the repo).
- `scripts/clickup-task-queue.sh` and PR merges can trigger it: `curl -X POST "$COOLIFY_DEPLOY_WEBHOOK"`.
- Optional: add a `workflow_dispatch` deploy job later; not required for the first deploy.

## 4. First-boot order

1. `lifeos-data` up → run `backend/migrations/` (TASK-002's sqlx migrations) via backend startup or one-shot job.
2. `lifeos-backend` deploy → `GET /health/ready` must return 200 (DB + Valkey reachable).
3. `lifeos-laya` deploy → backend `/health/ready` extended check (TASK-201).
4. Backups task active → verify one encrypted Garage object lands (§6).

## 5. Verification (DEP-001 acceptance)

- [x] Guard 0 reasoning recorded: live environment findings + each layout decision with its why
- [x] All resources green in Coolify; zero unhealthy LifeOS resources (`list_unhealthy_resources` reports none in LifeOS)
- [x] `/health/live` + `/health/ready` 200 over `https://api.lifeos.raqemi.com`
- [x] WebSocket hub reachable through the proxy (TASK-003)
- [x] Nightly backup object present in Garage (encrypted, verified round-trip)
- [x] Rollback path tested once (Coolify `rollback_application` to the previous finished commit → health 200 → roll-forward → health 200)

Evidence date: 2026-12-18.

## 6. Backups — nightly encrypted `pg_dump` → Garage

The production DB is the `postgres` compose service inside `lifeos-backend` (Coolify-native `manage_backup` only targets standalone databases, so backups run as a scheduled task in that container). Timescale backup tooling is intentionally not needed: plain SQL dumps include the Timescale/pgvector schemas for a small single-node DB.

- **Script:** [`deploy/backup-postgres.sh`](./backup-postgres.sh) — `pg_dump --no-owner --no-privileges` → `gzip -9` → verify the `PostgreSQL database dump complete` marker → `openssl enc -aes-256-cbc -salt -pbkdf2 -iter 200000 -md sha256 -pass env:BACKUP_ENCRYPTION_KEY` → `boto3` path-style `put_object`. It prints `backup-ok s3://<bucket>/<key> bytes=<n>` on success.
- **Wiring:** `docker-compose.yml` forwards `S3_*`, `BACKUP_ENCRYPTION_KEY`, `BACKUP_PREFIX` into the `postgres` service. The Coolify app env vars `BACKUP_ENCRYPTION_KEY` (`openssl rand -base64 32`, never logged/committed) and `BACKUP_PREFIX=daily` live only in Coolify. Coolify deploys this compose file from `/data/coolify/applications/<uuid>/` without the repo tree, so the script is **not** bind-mounted (a relative file mount becomes an empty directory there); each scheduled task fetches the script from the pinned release tag instead: `curl -fsSL -o /tmp/lifeos-backup.sh https://raw.githubusercontent.com/mubtikr/lifeos/v0.30.0/deploy/backup-postgres.sh && sh /tmp/lifeos-backup.sh`. Bump the tag ref in the task commands whenever the script changes.
- **Schedule:** Coolify scheduled task `lifeos-nightly-backup` (`f4hue3a7j09syfyfaraxvsed`) on `lifeos-backend`, container `postgres`, command `curl -fsSL -o /tmp/lifeos-backup.sh https://raw.githubusercontent.com/mubtikr/lifeos/v0.30.0/deploy/backup-postgres.sh && sh /tmp/lifeos-backup.sh`, cron `0 3 * * *` UTC, timeout 300 s. Run it on demand with `manage_scheduled_task action=execute`.
- **Object key:** `${BACKUP_PREFIX}/<yyyy-mm-dd>/lifeos-<utc-stamp>.sql.gz.enc` in `S3_BUCKET` (dated prefixes replace Garage versioning).
- **Verify:** `curl -fsSL -o /tmp/lifeos-backup.sh https://raw.githubusercontent.com/mubtikr/lifeos/v0.30.0/deploy/backup-postgres.sh && sh /tmp/lifeos-backup.sh verify` lists the newest object under `${BACKUP_PREFIX}/`, downloads it, decrypts it, checks the gzip stream and dump-complete marker, and prints `backup-verify-target s3://<bucket>/<key> bytes=<n>` then `backup-verify-ok bytes=<n>` — a non-destructive restore smoke check (no database writes, no secret output).

**Restore** (inside the `postgres` container, `BACKUP_ENCRYPTION_KEY` in env):

```sh
boto3 ... # download s3://$S3_BUCKET/daily/<date>/lifeos-<stamp>.sql.gz.enc to /tmp/r.enc
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -md sha256 \
  -pass env:BACKUP_ENCRYPTION_KEY -in /tmp/r.enc | gzip -dc | psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"
```

## 7. Rollback procedure

1. `list_deployments` (or the Coolify Deployments tab) → copy the commit of the last known-good `finished` deployment.
2. `rollback_application action=rollback uuid=<app> data={commit: "<sha>"} confirm=true` (UI: Redeploy on that deployment).
3. Wait for the deployment to finish → `GET /health/live` and `GET /health/ready` must return 200 (`{"database":"ok","valkey":"ok"}`).
4. Roll forward by redeploying the current `main` commit the same way once the fix is on `main`.
