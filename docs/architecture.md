# Architecture Overview & Implementation Plan

This document summarizes the verified architecture, the boundary between OpenClaw-native features and project-specific services, and the phased implementation roadmap derived from `tech-specs.md`.

---

## 1. System Boundary: OpenClaw Native vs. Custom Services

Per `tech-specs.md` §5 and §21, **OpenClaw** is the primary agent runtime. We do not rebuild capabilities OpenClaw already provides reliably; we add project-specific services only for measured durability, security, or integration gaps.

| Capability | Owner | Rationale (Verified 2026-12-07) |
|---|---|---|
| Discord Gateway, threads, slash commands, DM pairing, guild allowlists | **OpenClaw (native)** | Verified in `docs.openclaw.ai/channels/discord`: native Discord bot gateway, SQLite thread bindings, slash command registration, and Discord exec approvals (`DISCORD_BOT_TOKEN`). |
| Agent loop, tool routing, session state, scheduled reminders/cron | **OpenClaw (native)** | Verified in `docs.openclaw.ai/automation/cron-jobs`: native `openclaw automations` persistent scheduler, isolated sessions, and webhook triggers. |
| Tool execution sandboxing | **OpenClaw (native, explicitly enabled)** | Verified in `docs.openclaw.ai/gateway/sandboxing`: sandboxing is **off by default** (`agents.defaults.sandbox`) and must be explicitly configured (`mode: "non-main"`, `scope: "session"`), with `tools.elevated` disabled. |
| Unified `/v1` inference API & free-tier failover (`free-auto`) | **LiteLLM Proxy** | Routes OpenAI-compatible calls across Gemini Developer API, Groq, NVIDIA NIM, and OpenRouter `:free` with explicit cooldowns and virtual keys. Paid fallback disabled by default. |
| Runtime secrets retrieval from OCI Vault | **Custom `secrets-broker` + launcher** | **Verified gap:** `docs.litellm.ai/docs/secret` confirms LiteLLM secret-manager integrations require a paid Enterprise license and do not include OCI Vault. Custom broker uses VM Instance Principal -> local Unix socket allowlist -> ephemeral in-memory injection (no `.env` on disk). |
| Durable task ledger, leases, idempotency & human approval API | **Custom `task-api` + PostgreSQL + queue** | Required by `tech-specs.md` §5–6 so long-running jobs, retries, and approval gates survive crashes/reboots transactionally outside OpenClaw's in-process store. |
| Isolated UI browser workflows | **Custom `worker-browser` (Playwright)** | Separate non-root container (`no-new-privileges`, no Docker socket, SSRF/metadata IP blocking) invoked only for explicit UI-only tasks. |
| Offsite + local backups & `age` Vault export | **Custom `backup` service (Restic + rclone + `age`)** | Automates PostgreSQL `pg_dump`, OpenClaw state, and `age`-public-key-encrypted Vault export to Google Drive + MEGA/Koofr, plus Windows `restic copy`. |
| Windows operator UX | **PowerShell scripts (`setup/*.ps1`)** | Windows PowerShell 5.1+ scripts (`preflight`, `setup`, `configure`, `deploy`, `status`, `backup`, `verify-backups`, `recover`, `update`, `destroy`). |

---

## 2. Resource Budget on OCI `VM.Standard.A1.Flex` (2 OCPU / 12 GB RAM)

| Component | Target RAM Budget | Notes |
|---|---:|---|
| OS, Docker Engine, Tailscale | 1.0–1.5 GB | Ubuntu Server ARM64 LTS (`aarch64`) |
| `postgres` | 0.5–1.0 GB | Operational DB + LiteLLM virtual-key/spend state |
| `litellm` | 0.5–1.0 GB | Inference router (`free-auto`), loopback/tailnet only |
| `openclaw` | 0.5–1.0 GB | Primary agent runtime + Discord channel |
| `secrets-broker` + `task-api` + queue/scheduler | 0.4–0.8 GB | Lightweight Python 3.12 services |
| `worker-browser` (Playwright, on-demand profile) | 1.5–3.0 GB | Concurrency = 1; started only when needed |
| Optional `searxng` | 0.5–1.0 GB | Internal-only search adapter |
| Headroom / page cache | ~3.5–5.5 GB | Prevents OOM under burst load |

---

## 3. Minimum Viable Deployment (MVD) Scope

Before enabling optional components (`worker-browser`, `searxng`, `CLIProxyAPI`, Cloudflare Tunnel):
1. OCI VCN + private/tailnet-locked `VM.Standard.A1.Flex` + OCI Vault + Instance Principal IAM policy (via Terraform + cloud-init).
2. Tailscale enrolled on OCI VM, Windows PC, and Android phone.
3. Core Compose profile: `postgres`, `secrets-broker`, `litellm` (with at least 1–2 verified free providers such as Gemini Developer API + Groq), and `openclaw` (Discord channel enabled, sandbox enabled, `tools.elevated` disabled).
4. Backup pipeline verified (`age` Vault export + `pg_dump` + OpenClaw state -> Google Drive + MEGA/Koofr).

---

## 4. Phased Implementation Plan (from `tech-specs.md` §15)

1. **Phase 1 (Current):** Repo scaffold, `.gitignore`, `AGENTS.md`, beginner `README.md`, `docs/service-signups.md`, `docs/architecture.md`, `docs/decision-log.md`, `setup/preflight.ps1`, `setup/setup.ps1`.
   - *Acceptance gate:* Clean-machine preflight explains prerequisites and missing manual steps on Windows PowerShell 5.1+.
2. **Phase 2:** Signup/credential manifest schemas, PowerShell `authenticate.ps1` & `collect-secrets.ps1` (masked input, no transcript exposure).
3. **Phase 3:** Terraform (`infrastructure/terraform/`) + cloud-init (`infrastructure/cloud-init/`) for OCI VCN, A1 Flex VM, Vault, Dynamic Group, IAM policies. *Requires human approval before `apply`.*
4. **Phase 4:** Core Docker Compose (`linux/arm64` pinned images) + PostgreSQL migrations & persistence verification.
5. **Phase 5–7:** `secrets-broker`, LiteLLM `free-auto` config + provider capability/quota test suite (`tests/integration/`).
6. **Phase 8–10:** OpenClaw pinned config + sandbox hardening, `task-api` / durable queue / scheduler, API-first search, on-demand `worker-browser`.
7. **Phase 11–13:** Discord slash-command/approval end-to-end tests, `agent-memory` Git sync, Restic + `age` multi-destination backup/verify, Tailscale & prompt-injection security audit.
8. **Phase 14–15:** Clean-room beginner acceptance test + full disaster recovery (`recover.ps1`) and release rollback (`update.ps1`) verification.

## Free-First Routing Policy (Eidolon)

- LiteLLM is the authoritative inference router; Eidolon owns the provider registry and free-only policy.
- Kilo Code retains native per-agent model selection and connects via logical aliases.
- OpenClaw uses the same gateway with its own logical aliases.
- Kilo Auto Free remains an optional independent fallback, not a dependency.
- No paid fallback is permitted, even if all free providers are exhausted.
- Every fallback must preserve required model capabilities.
- Provider quota exhaustion tracked separately from transient service failures.
- All routing decisions observable and auditable.
- Free and paid API keys/deployments are separated; paid deployments disabled by default.
