# Decision Log & Verification Record

This file records repository inspections, verified external documentation facts, specification discrepancies, and architectural decisions per `tech-specs.md` §24.

---

## 2026-12-07 — Initial Repository Inspection & Specification Verification

### 1. Repository State at Start
- Inspected `/home/nathan/9muses/`: contained only `tech-specs.md` (1,655 lines). No `.git` history, no `AGENTS.md`, no `README.md`, no Terraform/Compose/Python/PowerShell code existed yet.
- Initiated Phase 1 scaffold inside `/home/nathan/9muses/`.

### 2. Verified External Documentation Facts
| Topic | Verified Fact | Date Checked | Source URL |
|---|---|---|---|
| **OCI Always Free Compute & Storage** | `VM.Standard.A1.Flex` grants 1,500 OCPU-hours and 9,000 GB-hours/month (equivalent to 2 OCPUs + 12 GB RAM continuously). Minimum boot volume is 47 GB (50 GB default) out of 200 GB combined Always Free block/boot storage and 5 volume backups in the **home region**. Out-of-capacity errors are normal for A1 Flex. Idle Always Free A1 VMs may be reclaimed if 95th percentile CPU < 20%, network < 20%, and memory < 20% over 7 days. | 2026-12-07 | https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm |
| **OCI Always Free Vault** | Software-protected master encryption keys are free; 20 HSM-protected key versions and 150 Always Free secrets (up to 40 versions per secret) across any number of vaults in the tenancy. Virtual private vaults are not Always Free. | 2026-12-07 | https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm |
| **Gemini Developer API Quotas** | Rate limits (RPM, TPM, RPD) apply **per Google Cloud project**, not per API key. RPD resets at midnight Pacific time. Free tier exists per project; Tier 1 requires active billing. | 2026-12-07 | https://ai.google.dev/gemini-api/docs/rate-limits |
| **LiteLLM Secret Management** | LiteLLM supports `os.environ/VAR_NAME` in `config.yaml`. Built-in secret-manager integrations (AWS, Azure, GCP, HashiCorp Vault, CyberArk) require a **LiteLLM Enterprise** license and do **not** include OCI Vault. | 2026-12-07 | https://docs.litellm.ai/docs/secret ; https://docs.litellm.ai/docs/proxy/configs |
| **OpenClaw Native Features** | OpenClaw natively supports Discord bot channels (`DISCORD_BOT_TOKEN`, slash commands, threads, pairing/guild allowlists, exec approvals) and persistent scheduled automations (`openclaw automations`). Sandboxing (`agents.defaults.sandbox`) is **off by default** and must be explicitly enabled. | 2026-12-07 | https://docs.openclaw.ai/channels/discord ; https://docs.openclaw.ai/automation/cron-jobs ; https://docs.openclaw.ai/gateway/sandboxing |

### 3. Architectural Implications & Gaps Identified
1. **Custom `secrets-broker` + ephemeral launcher is mandatory:** Because LiteLLM's native secret-manager hooks are Enterprise-only and do not support OCI Vault, LiteLLM and OpenClaw will use a narrowly scoped launcher/broker pattern (fetching secrets from OCI Vault via VM Instance Principal over an authenticated local Unix socket and injecting them into process memory/environment at launch without writing persistent `.env` files to disk).
2. **Windows PowerShell 5.1 compatibility:** Clean Windows 10/11 machines ship with Windows PowerShell 5.1 by default (verified locally on host as `5.1.26100.9818`). All `setup/*.ps1` scripts must avoid PowerShell 7-only syntax (such as `??`, `&&`, or `ConvertFrom-Json -AsHashtable`) so beginners do not have to install PowerShell 7 first.
3. **Minor formatting note in `tech-specs.md`:** Line 1248 in `tech-specs.md` contains literal `\n` characters collapsing the Google Drive, MEGA, Koofr, Bitwarden, and Qwen table rows onto one line; `docs/service-signups.md` renders all of these cleanly as full sections.

### 4. Unresolved / Pending Verification for Subsequent Phases
- Exact pinned ARM64 (`linux/arm64`) container image tags/digests for OpenClaw, LiteLLM, PostgreSQL, Redis, and Playwright (to be verified with `docker buildx imagetools inspect` in Phase 4).
- Live verification of free-tier model IDs and tool-calling behavior for Gemini Developer API, Groq, NVIDIA NIM, and OpenRouter `:free` (Phase 5).
- Live test of MEGA vs. Koofr `rclone` reliability and free-tier transfer limits (Phase 12).
