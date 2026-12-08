# Self-Hosted Personal Agent Platform

> **Status:** Phase 1 Scaffold (`v0.1.0`) — Local setup check (`preflight.ps1` / `preflight.sh`), documentation, and project structure are ready. Cloud provisioning, container services, and recovery scripts will be built in subsequent phases.

> **IMPORTANT APPROVAL & COST WARNING**
> Nothing in this repository creates cloud servers, spends money, or opens public internet ports automatically. Creating cloud infrastructure (`terraform apply`), turning on paid AI models, or exposing public endpoints **always requires your explicit approval** first.

---

## 1. What This System Does (and Does Not Do)

This project builds a private, self-hosted AI assistant that runs 24/7 on a free Oracle Cloud virtual server and talks to you exclusively through **Discord** (on your Android phone or Windows PC).

### What it does
- **Private Discord chat:** You chat with your assistant in Discord threads—no custom phone app or public web chat page needed.
- **Free-first AI routing:** Routes requests across free AI model providers (such as Google Gemini, Groq, NVIDIA, and OpenRouter free routes) through a single private gateway (LiteLLM).
- **Durable background tasks & schedules:** Runs tasks and scheduled checks even after you close Discord, using OpenClaw + a PostgreSQL database so work survives restarts.
- **On-demand browser automation:** Can optionally run an isolated Playwright browser worker for specific tasks that only work on a website UI (disabled/separated by default for safety).
- **Shared Markdown memory:** Stores long-term project notes in a private GitHub repository (`agent-memory`).
- **Encrypted backups & disaster recovery:** Stores encrypted backups in Google Drive, MEGA (or Koofr), and optionally your Windows PC, with secrets stored in Oracle Cloud Vault and recoverable via your personal Bitwarden vault.

### What it does NOT do
- **Not guaranteed uptime:** It runs on a single free Oracle Cloud virtual machine (VM). Oracle can reclaim idle Always Free VMs or run out of free capacity in a region. This platform is designed to be **rebuilt from backups**, not treated as high-availability enterprise hosting.
- **Not a public website:** Services are locked behind **Tailscale** (a private encrypted mesh network between your own devices). There is no public web chat UI.
- **Not free of rate limits:** Free AI APIs have strict requests-per-minute and daily limits. Heavy bursts can trigger temporary fallbacks or cooldowns.
- **Not an autonomous spender:** Paid AI fallbacks and paid cloud resources are **disabled by default**.

---

## 2. Expected Cost & Free-Tier Limitations

- **Target monthly cost:** **$0/month** (best-effort).
- **Hosting:** Oracle Cloud Infrastructure (OCI) **Always Free** Ampere A1 (`VM.Standard.A1.Flex`: 2 OCPUs, 12 GB RAM, 50–100 GB boot disk within the 200 GB Always Free block-storage allowance).
  - *Caveat 1 — Capacity:* Oracle's free ARM64 capacity can be temporarily unavailable in popular home regions.
  - *Caveat 2 — Idle reclamation:* Oracle may reclaim Always Free VMs if CPU, network, and A1 memory utilization stay below 20% for 7 days. Never fake artificial load; instead rely on automated backups and rebuild scripts.
  - *Caveat 3 — Identity verification:* OCI account signup normally requires a credit/debit card for identity verification even when only using Always Free resources.
- **Inference (AI models):** Uses free developer tiers (Google AI Studio, Groq, NVIDIA, OpenRouter `:free`, etc.). Free tiers can change quotas, retire models, or require phone/card verification at provider discretion.
- **Backups:** Uses free cloud storage allowances (Google Drive 15 GB shared with Gmail/Photos, MEGA 20 GB nominal or Koofr 10 GB) plus your own Windows disk.

---

## 3. Glossary (Plain-Language Terms)

If you have never worked with cloud servers before, here is what the key terms in this guide mean:

- **Terminal / PowerShell:** A text window on Windows where you type or paste commands instead of clicking buttons. Open it by pressing the Windows key, typing `PowerShell`, and pressing Enter.
- **API key:** A secret password-like string issued by a service (like Google AI Studio or Groq) so your server can talk to it programmatically. Never share or paste API keys into chat.
- **OAuth:** A login flow where a website asks you to sign in and click "Allow" (for example, granting backup access to Google Drive) so an app gets a token without ever knowing your main password.
- **SSH key:** A pair of cryptographic files (one public lock, one private key) used to log in to a Linux server or GitHub repository without typing a password.
- **Tailscale:** A private virtual network app installed on your phone, Windows PC, and Oracle server so they can talk directly over encrypted connections without exposing your server to the public internet.
- **Terraform & Terraform state:** Terraform is a tool that reads text files describing your cloud server and creates them automatically. **Terraform state** is the local record file tracking what Terraform created—it can contain sensitive metadata and must never be shared or committed to Git.
- **Docker Compose:** A tool that runs each part of the platform (database, AI gateway, Discord bot, agent runtime) in its own isolated mini-box ("container") on the server.

---

## 4. Accounts You Need Before Starting

See [`docs/service-signups.md`](docs/service-signups.md) for step-by-step instructions, official URLs, scopes, and safety checks.

### Required Accounts
1. **Oracle Cloud Infrastructure (OCI)** — Free cloud server, private network, and OCI Vault (secrets storage).
2. **Discord** — Your chat app on Windows and Android, plus a Discord Bot application in the Discord Developer Portal.
3. **Tailscale** — Mandatory private network connecting your Windows PC, Android phone, and Oracle server.
4. **GitHub** — Private repository for this code and a separate private `agent-memory` repository.
5. **At least one free AI provider** — Recommended starter: **Google AI Studio** (Gemini Developer API) and/or **Groq** / **OpenRouter** / **NVIDIA Build**.
6. **Backup storage & recovery**:
   - **Google Drive** (offsite backup copy A)
   - **MEGA** (offsite backup copy B; **Koofr** if MEGA proves unreliable)
   - **Bitwarden** (personal password manager where *you* store your `age` recovery private key and Restic backup passwords—the server never accesses Bitwarden).

### Optional Accounts
- Additional AI providers (Mistral, Cerebras, Kilo Gateway).
- Cloudflare (only if you later opt in to a public webhook/endpoint after a security review).

---

## 5. Local Computer Prerequisites (Windows PC)

Your Windows PC is the control, setup, and recovery machine (no Linux VM or WSL is required for normal operation):

- **OS:** Windows 10 or Windows 11 (64-bit) with built-in **Windows PowerShell 5.1+** (or PowerShell 7+).
- **Software checked by `preflight.sh`:**
  - `git` (version control)
  - `terraform` (cloud infrastructure provisioning)
  - `oci` (Oracle Cloud CLI)
  - `tailscale` (private networking client)
  - `restic` & `rclone` (encrypted backups)
  - `age` (secret recovery archive encryption)
  - Optional: **VS Code** + **Kilo Code** extension for agent-assisted edits and local validation.

---

## 6. Quick Start (Windows PowerShell)

1. **Open PowerShell** in this repository folder (for example, `cd C:\path\to\eidolon`).
2. **Run the read-only preflight check** (makes no changes, creates no cloud resources):
   ```powershell
   .\setup\preflight.sh
   ```
   This inspects your OS, PowerShell version, disk space, and installed tools, and tells you exactly what is missing.
3. **Follow the account signup checklist** in [`docs/service-signups.md`](docs/service-signups.md).
4. **Launch the guided setup wizard** (Phase 1 currently runs preflight and shows upcoming phases; provisioning phases will prompt for confirmation once implemented in Phases 3+):
   ```powershell
   .\setup\setup.sh
   ```
   To preview what the wizard will check without changing anything:
   ```powershell
   .\setup\setup.sh -WhatIf
   ```

---

## 7. Documentation Map

- [`docs/service-signups.md`](docs/service-signups.md) — Step-by-step signup URLs, required permissions, and safe credential entry rules.
- [`docs/architecture.md`](docs/architecture.md) — System design, OpenClaw-native vs. custom services breakdown, and the 15-phase roadmap.
- [`docs/decision-log.md`](docs/decision-log.md) — Verified technical facts, official doc checks, and architectural decisions.
- [`AGENTS.md`](AGENTS.md) — Strict rules for AI coding agents working in this repository.
- [`tech-specs.md`](tech-specs.md) — Full authoritative project specification.

---

## 8. Teardown (How to Stop & Delete Cloud Resources)

*(Full automated script `.\setup\destroy.sh` will be delivered with Terraform in Phase 3.)*

When you want to delete all Oracle Cloud resources created by this project:
1. Run `.\setup\destroy.sh` (or `terraform destroy` inside `infrastructure/terraform/`) and review the exact list of resources to be deleted.
2. Confirm destruction explicitly when prompted.
3. Log in to the [Oracle Cloud Console](https://cloud.oracle.com/) and verify that the Compute instance, Boot Volume, VCN, and Vault secrets show as **Terminated / Deleted** so no orphaned storage or resources remain.

---

## 9. Disaster Recovery (Rebuilding After VM Loss)

*(Full automated script `.\setup\recover.sh` will be delivered in Phase 12/15.)*

Because Oracle can reclaim an idle Always Free VM, recovery assumes the old VM and its disk are completely gone:
1. Sign in to **Bitwarden** to retrieve your Restic repository password and your `age` private recovery key (never stored on the server).
2. Authenticate your Windows PC to **OCI** and **Tailscale**.
3. Run `.\setup\recover.sh` and pick a backup source (**Google Drive**, **MEGA/Koofr**, or your **Windows local backup**).
4. Review and approve the Terraform plan to recreate the OCI VM, network, and Vault.
5. The recovery workflow restores your encrypted secrets into the new OCI Vault, restores PostgreSQL and OpenClaw memory/state, re-enrolls Tailscale, and runs smoke tests before reporting success.
