# Service Signups & Manual Authorization Checklist

Some setup steps cannot—and should not—be automated by scripts or AI agents: creating accounts, passing identity/phone/card checks, accepting legal terms, and clicking OAuth consent screens. Complete the items you need below, then store secrets **only** via the PowerShell local prompts (never paste secrets into an AI chat window).

---

## Required Services

### 1. Oracle Cloud Infrastructure (OCI)
- **Purpose:** Hosts the Always Free ARM64 server (`VM.Standard.A1.Flex`), VCN network, and OCI Vault (secrets storage).
- **Official URL:** <https://www.oracle.com/cloud/free/> (Console: <https://cloud.oracle.com/>)
- **Free account sufficient?** Yes (Always Free tier).
- **Verification:** Credit/debit card and phone verification are normally required at signup for identity protection even for Always Free accounts.
- **Setup notes:**
  - Pick your **Home Region** carefully—Always Free Compute, Block Volume, and Vault resources must live in your home region and the home region cannot be changed later.
  - **Capacity warning:** A1 Flex (ARM64) instances are frequently out of capacity in popular regions (e.g., `us-ashburn-1`, `ca-toronto-1`). If you haven't selected a home region yet, check OCI Console → Compute → Create Instance → select `VM.Standard.A1.Flex` to see which regions currently have availability before committing. Once a home region is selected, it cannot be changed.
  - Check **Governance & Administration -> Limits, Quotas and Usage** in the Console to confirm Always Free A1 (`VM.Standard.A1.Flex`) and Vault limits in your tenancy.
  - Do **not** upgrade to a paid plan or enable billable services without understanding compartment quotas and budget alerts.
- **Local CLI authorization:** Install OCI CLI on Windows and run `oci session authenticate` (or configure API signing key via `oci setup config` without sharing private keys).
- **CLI setup (API signing key method):**
  1. Generate an RSA key pair:
     ```bash
     mkdir -p ~/.oci
     openssl genrsa -out ~/.oci/oci_api_key.pem 2048
     openssl rsa -pubout -in ~/.oci/oci_api_key.pem -out ~/.oci/oci_api_key_public.pem
     chmod 600 ~/.oci/oci_api_key.pem
     ```
  2. Upload the public key in OCI Console → **Profile → My Profile → API Keys → Add API Key**.
  3. Copy the displayed **fingerprint** into `terraform.tfvars`.
  4. Set `private_key_path` in `terraform.tfvars` to `~/.oci/oci_api_key.pem`.
  5. Verify with: `oci iam region list --auth api_key`
- **CLI setup (session token method, recommended for operator machine):**
  1. Run `oci session authenticate` (opens browser OAuth flow).
  2. Session token stored in `~/.oci/config` and `~/.oci/sessions/DEFAULT/`.
  3. Verify with: `oci iam region list --auth security_token`
### GitHub Actions Cron (External Trigger for OCI A1 Capacity Retry)
- **Purpose:** Automates `terraform apply` retries for `VM.Standard.A1.Flex` capacity exhaustion, since OCI A1 capacity is frequently unavailable.
- **Setup:**
  1. Workflow file: `.github/workflows/oci-provision.yml` (runs every 5 minutes via `repository_dispatch`, with a built-in `*/5` cron fallback).
  2. Add repository secrets under Settings → Secrets and variables → Actions: `OCI_USER_OCID`, `OCI_TENANCY_OCID`, `OCI_FINGERPRINT`, `OCI_PRIVATE_KEY_PEM`, `OCI_REGION`, `OCI_NAMESPACE`, `SSH_PUBLIC_KEY`, `TAILSCALE_AUTH_KEY`.
  3. Terraform state is stored in OCI Object Storage bucket `eidolon-tfstate` (namespace `yzinm2tetduk`); the workflow downloads/uploads `terraform.tfstate` via the OCI CLI (no customer secret keys required).
  4. Create a fine-grained PAT scoped to `nathan-ts/eidolon` with **Contents: Read and write** + **Actions: Read and write**.
  5. Configure cron-job.org to POST to `https://api.github.com/repos/nathan-ts/eidolon/dispatches` with headers `Authorization: Bearer <PAT>`, `Content-Type: application/json`, `Accept: application/vnd.github+json` and body `{"event_type":"oci-provision"}` every 5 minutes.
- **Revocation:** Revoke the PAT in GitHub Settings → Developer settings → Fine-grained tokens.

Install all required tools on Windows using [Chocolatey](https://chocolatey.org/install):

```powershell
# Install Chocolatey (run as Administrator)
Set-ExecutionPolicy Bypass -Scope Process -Force
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Install required tools
choco install git -y
choco install terraform -y
choco install oci-cli -y
choco install tailscale -y
choco install age -y
choco install restic -y

# Optional
choco install docker-desktop -y
choco install python312 -y
```

Verify installation:
```powershell
.\setup\preflight.ps1
```

After completing OCI account setup and CLI authentication:

1. **Copy the template:**
   ```bash
   cp infrastructure/terraform/terraform.tfvars.example infrastructure/terraform/terraform.tfvars
   ```
2. **Fill in values** (see `terraform.tfvars.example` for all fields):
   - `tenancy_ocid`, `user_ocid` — from OCI Console
   - `fingerprint` — from uploaded API key
   - `private_key_path` — path to your OCI API private key PEM
   - `region` — your home region (e.g., `ca-toronto-1`)
   - `compartment_id` — use tenancy OCID for root compartment
   - `ssh_public_key` — your SSH public key (`cat ~/.ssh/id_ed25519.pub`)
   - `tailscale_auth_key` — one-time auth key from Tailscale Admin Console
3. **Initialize Terraform:**
   ```bash
   cd infrastructure/terraform
   terraform init
   ```
4. **Review the plan (no changes made):**
   ```bash
   ./plan.sh    # or .\plan.ps1 on Windows
   ```
   This saves a timestamped plan to `plans/` and prints the exact `terraform apply` command.
5. **Apply (requires explicit approval):**
   ```bash
   terraform apply plans/plan-<timestamp>.tfplan
   ```
   > **Approval gate:** Review the plan output carefully before typing `yes`. This creates cloud resources (VM, VCN, Vault, IAM). No money is spent on Always Free tier, but Oracle can reclaim idle VMs.
   > **Capacity note:** A1 Flex instances are frequently out of capacity. If `terraform apply` fails with "Out of host capacity", retry periodically — all other resources are already created and will be skipped. Use a retry loop: `while ! terraform apply -auto-approve; do sleep 300; done`

### 2. GitHub
- **Purpose:** Private repository for platform code + separate private `agent-memory` repository for shared Markdown notes.
- **Official URL:** <https://github.com/signup>
- **Free account sufficient?** Yes (GitHub Free supports unlimited private repositories).
- **Permissions / scopes:**
  - **Production VM (`agent-memory`):** Repository-specific SSH Deploy Key (read/write **only** if memory sync is enabled on that repo) or read-only Deploy Key for production code pulls. Never reuse the same key across machines.
  - **Development agent (optional PR workflow):** Fine-grained Personal Access Token (PAT) scoped **only** to the target repository with `Contents: Read and write`, `Pull requests: Read and write`, and `Metadata: Read-only`. No admin or workflow-permission scopes.
- **Verification test:** `ssh -T git@github.com` or `git ls-remote` against the private repo.
- **Revocation / rotation:** Delete the Deploy Key in Repo -> Settings -> Deploy keys, or revoke the PAT in GitHub Settings -> Developer settings -> Fine-grained tokens.

### 3. Discord (Required — Exclusive Chat Interface)
- **Purpose:** Your only chat interface on Android and Windows.
- **Official URL:** <https://discord.com/developers/applications>
- **Free account sufficient?** Yes.
- **Manual steps:**
  1. Create a private Discord server (Guild) where only you (or explicitly allowlisted users) are members.
  2. In the Developer Portal, click **New Application**, go to **Bot**, and click **Reset Token** to generate your Bot Token (save it locally in a secure prompt later—never paste it into chat).
  3. Enable **Message Content Intent** under Privileged Gateway Intents only if needed by your OpenClaw channel config; leave Server Members / Presence intents off unless required.
  4. Under **OAuth2 -> URL Generator**, select scopes `bot` and `applications.commands`. Grant minimal permissions: View Channels, Send Messages, Send Messages in Threads, Create Public/Private Threads, Embed Links, Attach Files, Read Message History. Do **not** grant `Administrator`.
  5. Open the generated invite URL to add the bot to your private Discord server.
  6. Enable Discord **Developer Mode** in your user settings and copy your **User ID** and **Guild (Server) ID** for the allowlist.
- **Verification test:** Confirm the bot shows online after Phase 4+ deployment and responds only to your allowlisted User ID / Guild ID.
- **Revocation / rotation:** Click **Reset Token** in the Discord Developer Portal -> Bot, then update `discord-bot-token` in OCI Vault.

### 4. Tailscale (Required — Mandatory Private Network)
- **Purpose:** Encrypts private traffic between your Windows PC, Android phone, and OCI VM so internal services never touch the public internet.
- **Official URL:** <https://login.tailscale.com/start>
- **Free account sufficient?** Yes (Tailscale Personal Free plan supports up to 3 users / 100 devices).
- **Manual steps:**
  1. Create your tailnet and install the official Tailscale client on **Windows** and **Android**.
  2. When provisioning the OCI VM (Phase 3), generate a **one-time, short-lived, tagged auth key** in the Tailscale Admin Console (`Settings -> Keys`), or approve the node interactively in the Admin Console. Never commit auth keys or put them into Terraform state or cloud-init.
  3. Configure Tailscale ACLs to restrict admin/gateway ports (`4000` LiteLLM, OpenClaw gateway, SSH) to your personal devices. Keep **Tailscale Funnel disabled**.
- **Verification test:** `tailscale status` shows Windows PC, Android phone, and OCI VM online; `tailscale ping <vm-hostname>` succeeds.
- **Revocation / rotation:** Disable/remove the device or expire auth keys in Tailscale Admin Console -> Machines / Keys.

### 5. Bitwarden (Personal Recovery Vault)
- **Purpose:** Stores your **`age` private decryption key** and **Restic repository passwords** outside OCI.
- **Official URL:** <https://vault.bitwarden.com/#/register>
- **Free account sufficient?** Yes.
- **Hard security rule:** Never authorize the OCI VM, PowerShell scripts, or any AI coding agent to access your Bitwarden account. You retrieve recovery keys manually only during disaster recovery. Keep an offline emergency copy (e.g., encrypted USB or printed recovery sheet in a safe place).

---

## Offsite Backup Providers (Both Cloud Copies Required by Default)

### 6. Google Drive (Backup Destination A)
- **Official URL:** <https://drive.google.com/>
- **Free capacity:** 15 GB nominal (shared with Gmail and Google Photos—check actual free space before relying on it).
- **Authorization:** Run `rclone config` locally on Windows once to complete OAuth consent for a dedicated backup folder, then provision the refresh token into OCI Vault via PowerShell.
- **Revocation:** Remove app access in Google Account -> Security -> Third-party apps & services.

### 7. MEGA (Backup Destination B) — or Koofr Alternative
- **Official URL (MEGA):** <https://mega.nz/register> (20 GB nominal free, subject to free-tier transfer quotas; test `rclone` reliability and transfer limits before trusting it in production).
- **Alternative (Koofr):** <https://app.koofr.net/> (10 GB nominal free). Use Koofr **instead of** MEGA if MEGA fails reliability or transfer-quota tests.
- **Revocation:** Change password / revoke active sessions in MEGA or Koofr account security settings.

---

## Free AI Model Providers (Enable At Least One; All Optional Individually)

> **Policy:** Paid fallback is disabled by default. Verify current free-tier terms, rate limits, and data privacy policies at deployment time before enabling any provider.

### 8. Google AI Studio (Gemini Developer API)
- **Official URL:** <https://aistudio.google.com/>
- **Rate limits & terms:** <https://ai.google.dev/gemini-api/docs/rate-limits>
- **Free account sufficient?** Yes (Free tier available for eligible regions/models).
- **Important quota rule:** Create **one Google Cloud project** and **one API key** initially. Rate limits apply **per project**, not per key; creating extra keys in the same project does not increase quota, and rotating accounts/projects to evade limits is prohibited.
- **Data policy note:** Review Google's Free Tier vs. Paid Tier data logging/training terms in official pricing docs before sending sensitive personal data.
- **Minimal non-billable test:** List models or run a tiny 10-token prompt against the `generativelanguage.googleapis.com` endpoint.
- **Revocation:** Delete the API key in Google AI Studio -> API Keys.

### 9. Groq
- **Official URL:** <https://console.groq.com/>
- **Free account sufficient?** Yes (Developer free tier with RPM/TPM/TPD limits per model).
- **Setup:** Create an API key in Groq Console -> API Keys. Check current TPM limits (some models have tight TPM limits like 6k–12k TPM; do not send huge context prompts to low-TPM models).
- **Revocation:** Delete the key in Groq Console -> API Keys.

### 10. NVIDIA Build / NIM
- **Official URL:** <https://build.nvidia.com/>
- **Free account sufficient?** Yes (developer trial/free hosted credits or free endpoints subject to current NVIDIA terms; verify phone/account requirements and remaining credits at setup).
- **Setup:** Generate an NVIDIA API key (`nvapi-...`) for the OpenAI-compatible NIM endpoint (`https://integrate.api.nvidia.com/v1`).
- **Revocation:** Revoke key in NVIDIA Build API settings.

### 11. OpenRouter
- **Official URL:** <https://openrouter.ai/>
- **Free account sufficient?** Yes, for `:free` model routes (subject to daily/minute caps and current OpenRouter policies; verify privacy/logging settings on `:free` models).
- **Special 2-key workflow (`tech-specs.md` §21):**
  1. Manually create a short-lived **Management API key** in the OpenRouter dashboard.
  2. Supply it to the PowerShell secret script, which creates a restricted **inference key** (`:free`-only / spend limit = $0), stores the inference key in OCI Vault, and discards the Management key.
- **Revocation:** Revoke keys in OpenRouter -> Settings -> Keys.

### 12. Optional Extra Providers
- **Mistral:** <https://console.mistral.ai/> (disabled as of Nov 2026 as free usage was removed).
- **Kilo Gateway:** <https://app.kilo.ai/> (verify current free routes and privacy terms; do not assume paid Kilo Pass).
- **Cloudflare Tunnel (Public Ingress — Disabled by Default):** <https://dash.cloudflare.com/> — only set up if you explicitly approve an external webhook requirement and complete a separate security review.
