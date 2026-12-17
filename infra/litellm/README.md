# infra/litellm — System 2 LiteLLM Proxy (TASK-404)

Self-hosted LiteLLM Proxy that fronts OpenCode Go inference
(`https://opencode.ai/inference/go/v1`, OpenAI-compatible) and routes
**exclusively** to the 0-Day ZDR models listed in `config.yaml`:

| Tier | Models |
| --- | --- |
| Fast daily synthesis | `deepseek-v4.1-flash` (default, Doc 09 v3.3), `glm-5.3-flash` |
| Heavy strategy & correlation | `kimi-k3`, `qwen3.8-max`, `glm-5.3` |

## Deployment (Coolify, same pattern as `lifeos-laya`)

The proxy is its own internal resource on the shared Docker network — no
public domain. The Rust backend reaches it by compose DNS name
(`LITELLM_BASE_URL=http://lifeos-litellm:4000`).

Environment passed to the **proxy container only**:

- `OPENCODE_GO_API_KEY` — the OpenCode Go upstream key. It is never read by the
  Rust backend and never shipped in client binaries (Doc 04 §3.1-22).
- `LITELLM_MASTER_KEY` — the bearer the backend sends to the proxy. The same
  value is configured in the backend's environment.

`deploy/lifeos.env.example` already carries the System 2 section
(`SYSTEM2_PROVIDER`, `SYSTEM2_DEFAULT_MODEL`, `OPENCODE_GO_API_KEY`,
`LITELLM_MASTER_KEY`).

## Local run

```bash
cd infra/litellm
OPENCODE_GO_API_KEY=... LITELLM_MASTER_KEY=... docker compose -f compose.yml up
```

Then point the backend at it with `LITELLM_BASE_URL=http://127.0.0.1:4000`.
