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

**Deployed reality (2026-12-14):** production runs as **ONE dockercompose application resource** — `docker-compose.yml` with `COMPOSE_PROFILES=smoke` (postgres + valkey + the api build) in the LifeOS project, domain `https://api.lifeos.raqemi.com` routed to the `api` service via `docker_compose_domains`. Object storage = **Garage** (Shared project, `https://s3.raqemi.com`) — used via its public S3 API. The split layout below (native databases + separate backend app + data-stack.yml) remains the reference for when the backend moves to a dedicated server.

One server, one Coolify project (**LifeOS** → `production`):

| # | Resource | Type | Source | Notes |
|---|----------|------|--------|-------|
| 1 | `lifeos-data` | **Docker Compose** service | `deploy/data-stack.yml` | PostgreSQL 16 + TimescaleDB + pgvector **and** Valkey in one resource; private-network only (no domain). Locally verified: both services go healthy; `CREATE EXTENSION vector/timescaledb` succeed (see DEP-001). |
| 2 | `lifeos-backend` | **Application** | Git `mubtikr/lifeos`, branch `main`, build pack `dockerfile`, dockerfile path `backend/Dockerfile` | Port `8080`; health checks `GET /health/live` (liveness) + `GET /health/ready` (readiness, verifies DB + Valkey). Domain: `api.<your-domain>`. Auto-deploy on `main` push (Coolify webhook). |
| 3 | `lifeos-laya` | **Application** | Git same repo, build pack `dockerfile`, dockerfile path `services/laya-service/Dockerfile` | Internal only (no domain) until TASK-405 exposes the War Room; backend reaches it over the shared network. |
| 4 | *(no resource)* | Backups = scheduled job | backup script **wired by TASK-002** | Nightly encrypted `pg_dump` → **Garage** (S3-compatible, already deployed in the Shared project at `https://s3.raqemi.com`) — nothing to create. |

> TASK-001 creates `backend/Dockerfile` (multi-stage, <40 MB — Doc 06 Gate 7) and the real `docker-compose.yml` for local dev. This runbook only references them.

## 2. Environment variables (set in Coolify UI / env files — never in git)

Full template: [`deploy/lifeos.env.example`](./lifeos.env.example). Minimum to boot after TASK-003:

- `DATABASE_URL` — Coolify injects from the `lifeos-data` service (Postgres URL, SSL off on private network)
- `VALKEY_URL` — from the same compose service
- `LIFEOS_JWT_SECRET` / `ARGON2_PEPPER` — generate: `openssl rand -base64 48`
- `RUST_LOG=info`, `PORT=8080`

Later tasks append (each task's PR adds its own vars): APNs key + key id + team id (TASK-202), Resend/Brevo key (TASK-003 email), OpenCode Go / LiteLLM key (TASK-404), Brave/SearXNG (TASK-402A), Garage S3 keys (TASK-002 backups + photo storage), LiveKit (TASK-505A).

**Object storage (already live — nothing to deploy):** **Garage** v2.3.0 in the Coolify *Shared* project, S3 API at `https://s3.raqemi.com` (`web-`/`admin-s3.raqemi.com` for web/admin). Verified S3-compatible for LifeOS needs: signature v4, presigned URLs, multipart, all core endpoints, CORS, lifecycle expirations. Limitations baked into the design: no bucket versioning (→ dated backup prefixes), no server-side encryption (→ client-side encrypted dumps), no ACL/policies (→ Garage's own key-per-bucket permissions).

**AI defaults (Doc 09 v3.3):** the System 2 gateway (TASK-404, LiteLLM → OpenCode Go) defaults to **`deepseek-v4.1-flash`** (`SYSTEM2_DEFAULT_MODEL` in `lifeos.env.example`).

## 3. Deploy trigger from the agent pipeline

- Coolify application → **Webhook** tab → copy the deploy webhook URL.
- Store it as a GitHub secret `COOLIFY_DEPLOY_WEBHOOK` (name only — value lives in GitHub/Coolify, never in the repo).
- `scripts/clickup-task-queue.sh` and PR merges can trigger it: `curl -X POST "$COOLIFY_DEPLOY_WEBHOOK"`.
- Optional: add a `workflow_dispatch` deploy job later; not required for the first deploy.

## 4. First-boot order

1. `lifeos-data` up → run `backend/migrations/` (TASK-002's sqlx migrations) via backend startup or one-shot job.
2. `lifeos-backend` deploy → `GET /health/ready` must return 200 (DB + Valkey reachable).
3. `lifeos-laya` deploy → backend `/health/ready` extended check (TASK-201).
4. Backups job active → verify one R2 object lands.

## 5. Verification (DEP-001 acceptance)

- [ ] Guard 0 reasoning recorded: live environment findings + each layout decision with its why
- [ ] All resources green in Coolify; zero unhealthy (`list_unhealthy_resources` = 0)
- [ ] `/health/live` + `/health/ready` 200 over `https://api.<your-domain>`
- [ ] WebSocket hub reachable through the proxy (TASK-003)
- [ ] Nightly backup object present in R2
- [ ] Rollback path tested once (Coolify "Redeploy previous version")
