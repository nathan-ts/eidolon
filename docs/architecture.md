# Architecture Overview & Implementation Plan

This document describes Eidolon's current implementation direction, candidate hosting optimizations, portability requirements, and phased roadmap. The project is still a scaffold; architecture options in this document are not evidence that services have been deployed or tested.

---

## 1. System Boundary: Runtime vs. Project-Specific Services

OpenClaw is the current runtime candidate. Keep its native capabilities where they satisfy requirements; add project-specific services only for measured durability, security, or integration gaps.

| Capability | Initial owner / direction | Notes |
|---|---|---|
| Discord Gateway, threads, slash commands, DM pairing, guild allowlists | OpenClaw native | Retain Gateway mode if arbitrary message/event handling is required. |
| Discord slash commands, buttons, modals | OpenClaw Gateway initially; Cloudflare Worker HTTP endpoint is an optional alternative | Discord supports Gateway or HTTP interaction delivery. These are mutually exclusive for interactions. HTTP mode does not deliver arbitrary Gateway events. |
| Agent loop, tool routing, session state, scheduled reminders/cron | OpenClaw native | Validate persistence and recovery behavior in the pinned release. |
| Tool execution sandboxing | OpenClaw native, explicitly enabled | Sandboxing must be configured and tested; do not assume secure defaults. |
| Unified /v1 inference API and free-tier failover | LiteLLM Proxy candidate | Free-only policy must be enforced and tested; paid fallback must fail closed. |
| Runtime secrets retrieval | Custom secrets broker + launcher | Keep secrets access on the core host initially; no secrets in edge Workers or public client code. |
| Durable task ledger, leases, idempotency and human approval | PostgreSQL + task API / worker | PostgreSQL remains authoritative even if a managed queue is used. |
| Queue dispatch | Local dispatcher initially; Cloudflare Queues optional | Queue transports wake-up messages; it does not own task status or prove completion. |
| Browser workflows | Isolated Playwright worker | Core-host, on-demand specialist workload. |
| Backups | Restic + portable PostgreSQL dumps + application state | Keep independent offsite copies and test restores to both OCI and a local host. |

---

## 2. Database Strategy and Portability

### Recommendation: PostgreSQL with JSONB

Keep PostgreSQL as the operational source of truth. Eidolon's tasks, task attempts, leases, schedules, approvals, conversations, provider eligibility, quota records, and audit events have relational and transactional requirements. A document-only redesign would not make the platform inherently more portable.

Use PostgreSQL JSONB for variable-shaped provider responses, tool arguments/results, model metadata, and session metadata. This provides document flexibility while retaining relational constraints and transactions.

### Managed PostgreSQL is an optional hosting choice

Candidate managed services:
- **Neon Free:** database-focused managed PostgreSQL. Current allowance: 1 GB per project, 100 compute-unit hours per project/month, and 5 GB public network transfer per project/month. Compute scales to zero after 5 minutes idle and resumes on connection. Good for intermittent workloads, but enforce reconnect handling and monitor compute/transfer quotas.
- **Supabase Free:** managed PostgreSQL bundled with APIs, Auth, Storage and Realtime. Current allowance: 500 MB database, 5 GB egress and 1 GB file storage; free projects may pause after 7 days of low database activity. No automatic database backups on Free. Prefer it when the integrated backend features are useful, not merely to host PostgreSQL.
- **Aiven Free PostgreSQL:** a conventional managed PostgreSQL service with 1 CPU, 1 GB RAM and 1 GB storage, no time limit and no credit card requirement. It is single-node, limited to 20 connections, has no connection pooling or SLA, and may power off services after inactivity. Useful as a third provider/backup candidate, but its small storage and inactivity policy limit production suitability.
- **Self-hosted PostgreSQL:** remains the portability target for OCI or a future local Linux/Windows machine using Docker. The application must use standard PostgreSQL features and portable migrations, not provider-specific APIs.

These are ongoing free plans, not contractual guarantees that a provider will offer the same plan forever. Recheck terms and quotas before deployment. The best choice depends on the workload:
- **Neon** is the better fit for intermittent/low-duty-cycle access and a database-only service, provided the workload stays within 100 CU-hours/month. A 0.25 CU compute consumes that allowance after about 400 active hours, so it is not automatically suitable for a continuously busy database.
- **Supabase** may be preferable for a continuously used, low-volume database if 500 MB is sufficient and normal activity prevents the 7-day inactivity pause. It has no Neon-style monthly compute-hour quota on the Free plan, but the shared 500 MB compute, storage, egress, pause policy and lack of automatic backups are material constraints.
- **Aiven** offers a conventional 1 GB RAM / 1 GB storage node, but inactivity power-off, 20-connection limit and lack of pooling/SLA make it a constrained alternative.

For Eidolon, evaluate Neon and Supabase against measured database activity and storage before choosing. Keep the database provider replaceable and always maintain independent backups. A free plan is a cost target, not a reliability or permanence guarantee.

Do not make core correctness depend on Neon branching, Supabase Auth, proprietary extensions, or provider-specific SDK APIs. Use standard PostgreSQL, versioned SQL migrations, configurable connection strings, connection pooling/reconnect logic, and portable pg_dump/pg_restore backups. Test a clean restore into a local PostgreSQL container.

A document database such as Firestore is not the default. Firebase/Firestore is not a drop-in self-hosted database. A self-hosted document engine could be evaluated later for a concrete document-native requirement, but it would require an explicit portability, replication, query, transaction, backup, and migration assessment.

### Data placement

- Relational operational state: PostgreSQL.
- Variable structured payloads: PostgreSQL JSONB.
- Large binary artifacts: file/object storage, with references and metadata in PostgreSQL.
- Curated long-term human-readable memory: private GitHub agent-memory repository.
- Backups: encrypted Restic repositories and portable database dumps; never rely on a managed database as the only copy.

---

## 3. Optional Off-VM Service Architecture

These are candidates to evaluate, not approved or deployed dependencies. Recheck free-tier limits, regions, terms, data handling, and availability before implementation.

| Service | Candidate | Potential off-VM role | Limitations |
|---|---|---|---|
| PostgreSQL | Neon Free | Managed operational database | 1 GB/project, 100 CU-hours/project/month, 5 GB public transfer/project/month; compute scales to zero after 5 minutes; reconnect handling required. |
| PostgreSQL | Supabase Free | Alternative managed database + optional Auth/API/Storage/Realtime | 500 MB database, 5 GB egress, 1 GB file storage; projects pause after 7 days of low activity; no automatic Free-plan backups. |
| PostgreSQL | Aiven Free | Alternative conventional managed PostgreSQL | 1 CPU, 1 GB RAM, 1 GB storage; max 20 connections, no pooling/SLA; may power off after inactivity. |
| Discord HTTP interactions | Cloudflare Workers | Stateless command/component endpoint | Only suitable if required Discord features can use HTTP interactions; not a persistent Gateway bot. |
| Queue dispatch | Cloudflare Queues | Deliver task-dispatch messages to the core host | Transport only; 24-hour retention on Free plan; PostgreSQL remains authoritative. |
| Static assets | Cloudflare Pages | Optional static docs/assets | Not required for the Discord-only primary interface. |
| Search | External APIs | Avoid hosting SearXNG initially | Provider quotas, terms, privacy and availability apply. |

### Discord: HTTP interactions versus Gateway

Discord supports two mutually exclusive interaction-delivery modes:
1. Gateway events over a persistent WebSocket.
2. HTTP outgoing webhooks to a configured Interactions Endpoint URL.

An HTTP Worker can handle slash commands, buttons, selects, and modals if it validates Discord's Ed25519 signature and timestamp, handles the PING handshake, and acknowledges requests within Discord's deadline. Longer work should be deferred and dispatched asynchronously.

HTTP interactions do not replace arbitrary Gateway events, message monitoring, member events, or other persistent bot capabilities. Before moving Discord ingress off the VM, inventory the exact features OpenClaw needs. If Gateway events are required, retain a persistent bot connection on the core host or another always-running host.

The Worker must not expose the private agent API, database, or LiteLLM ports. Dispatch must be authenticated and narrowly scoped.

### Queue correctness

Cloudflare Queues may transport dispatch messages, but must not become the task source of truth. Messages can be duplicated, delayed, or expire. The core worker must claim a task transactionally from PostgreSQL, enforce idempotency, and commit terminal state there. Queue delivery is not task completion.

---

## 4. Core Execution Host

Keep these on the OCI VM initially:
- Agent runtime and persistent session/tool execution.
- LiteLLM or the selected inference gateway.
- Durable task workers and scheduler unless native runtime scheduling proves sufficient.
- On-demand Playwright browser worker.
- Secrets broker and live provider credentials.
- Tailscale and private service networking.

The OCI VM is the initial execution plane, not a permanent architectural dependency. Avoid splitting services just to save small amounts of RAM; every external dependency adds networking, authentication, monitoring, availability, and recovery work.

---

## 5. Portability Requirements

Eidolon should be deployable on OCI ARM64 and later on a more powerful local machine without redesigning its data model.

- Containerize application services and pin tested versions/digests.
- Verify multi-architecture images (linux/arm64 and the intended local architecture).
- Keep cloud-specific provisioning in provider-specific Terraform modules; keep application configuration provider-neutral.
- Use standard PostgreSQL and versioned migrations; avoid managed-provider-specific database APIs for core behavior.
- Use environment/configuration contracts rather than hard-coded hostnames or provider endpoints.
- Make queue transport replaceable behind a small interface; PostgreSQL task records remain authoritative.
- Keep file/object storage behind a storage adapter and maintain exportable artifacts.
- Test backups and restores to a local PostgreSQL container and local application deployment.
- Document how to switch from managed PostgreSQL to self-hosted PostgreSQL, including connection changes, migration, cutover, and rollback.

---

## 6. Resource Budget on OCI VM.Standard.A1.Flex (2 OCPU / 12 GB RAM)

The previous estimates are planning budgets, not measured consumption. Offloading database or ingress services may reduce memory use, but do not reduce the VM size or resource limits until a working deployment has been benchmarked.

| Component | Initial target RAM budget | Notes |
|---|---:|---|
| OS, Docker Engine, Tailscale | 1.0–1.5 GB | Ubuntu Server ARM64 LTS |
| PostgreSQL | 0.5–1.0 GB | Only if self-hosted; remove this allocation if managed PostgreSQL is selected |
| LiteLLM | 0.5–1.0 GB | Inference router, private access only |
| OpenClaw | 0.5–1.0 GB | Primary runtime candidate; measure actual use |
| Secrets broker + task API + local dispatch | 0.4–0.8 GB | Excludes any separate worker pool |
| Worker-browser | 1.5–3.0 GB | On-demand; concurrency = 1 |
| Optional SearXNG | 0.5–1.0 GB | Prefer external search APIs initially |
| Headroom / page cache | Remaining capacity | Must be measured under concurrent workload |

If Discord HTTP ingress and managed PostgreSQL are both selected, the corresponding VM containers can be removed. Do not assume this eliminates OpenClaw's own Discord Gateway dependency until verified.

---

## 7. Minimum Viable Deployment Scope

Before enabling optional components:
1. OCI VCN + private/tailnet-locked ARM64 VM + OCI Vault + least-privilege IAM.
2. Tailscale enrolled on the VM, Windows PC, and Android phone.
3. Core runtime and inference gateway with verified free-only routing.
4. PostgreSQL operational state, either self-hosted or managed; retain portable migrations and backups.
5. Task API/worker with durable state, idempotency, and recovery.
6. Verified backup pipeline and a tested local restore.
7. Discord integration matching the actual Gateway/HTTP feature requirements.

Optional managed services should be introduced one at a time and only after their free-tier limits, privacy, failure modes, and recovery paths are documented.

---

## 8. Phased Implementation Plan

The phase sequence remains subject to the private project decision log. Phase 3 infrastructure has not been implemented; evaluate the hosting split before Terraform and Compose become fixed assumptions.

1. **Phase 1:** Repo scaffold and documentation.
2. **Phase 2:** Signup/credential manifest schemas and secure local credential collection.
3. **Phase 3:** Terraform/cloud-init for the chosen core host and any explicitly selected external service integration. Keep provider-specific infrastructure modules separate.
4. **Phase 4:** Core containers, PostgreSQL schema/migrations, and persistence verification. Test both managed PostgreSQL connectivity and local PostgreSQL restore before choosing a production target.
5. **Phase 5–7:** Secrets broker, LiteLLM free-only configuration, provider capability/quota tests.
6. **Phase 8–10:** OpenClaw configuration, task API/worker, API-first search, on-demand browser worker.
7. **Phase 11–13:** Discord Gateway or HTTP interaction integration (based on feature audit), memory sync, backups, Tailscale and security tests.
8. **Phase 14–15:** Clean-room deployment, local-host portability test, disaster recovery and rollback verification.

## Free-First Routing Policy (Eidolon)

- LiteLLM is the proposed inference router; Eidolon owns the provider registry and free-only policy.
- Kilo Code retains native per-agent model selection and connects via logical aliases.
- OpenClaw uses the same gateway with its own logical aliases.
- No paid fallback is permitted, even if all free providers are exhausted.
- Every fallback must preserve required model capabilities.
- Provider quota exhaustion is tracked separately from transient service failures.
- All routing decisions are observable and auditable.
- Free and paid API keys/deployments are separated; paid deployments are disabled by default.


---

## 9. OCI Free Tier versus Pay As You Go Account

### Recommendation: consider upgrading the account, not the compute resource

OCI Pay As You Go (PAYG) account status is compatible with continued use of Always Free resources. Oracle's current documentation states that Always Free resources remain free for the life of the account, whether the account is Free Tier or paid. The Ampere A1 Always Free allowance remains the first 1,500 OCPU-hours and 9,000 GB-hours per month, equivalent to 2 OCPUs and 12 GB RAM continuously for a full month. Always Free block-volume storage is limited to 200 GB across the tenancy.

Official references:
- [OCI Always Free resources and capacity guidance](https://docs.oracle.com/en-us/iaas/Content/FreeTier/freetier_topic-Always_Free_Resources.htm)
- [Oracle Cloud Free Tier FAQ](https://www.oracle.com/cloud/free/faq/)

### Will PAYG allocate an instance faster?

A PAYG account has different capacity limits and access to additional Compute resource types. Oracle explicitly suggests upgrading to PAYG or another paid account type as an option when an Always Free instance cannot be created because of out-of-host-capacity errors.

However:
- Oracle publishes no guaranteed allocation time or provisioning priority for PAYG accounts.
- There is no official evidence that upgrading makes the same Always Free A1 shape provision in a predictable number of minutes or hours.
- PAYG may improve the chance of obtaining compute by making paid shapes and capacity pools available, but those resources incur charges unless they are within Always Free allowances.
- Oracle's published guidance says free capacity shortages can last several days. Trying another availability domain (where available) or waiting/retrying may still be necessary.

Therefore, describe PAYG as a possible capacity-access improvement, **not** a one-day provisioning guarantee. Do not budget or promise a specific speed-up.

### Can PAYG remain $0/month?

Yes, provided every resource and usage dimension stays within Always Free entitlements. Account upgrade alone does not convert eligible Always Free resources into paid resources. The A1 instance can remain $0 at up to 2 OCPUs and 12 GB RAM, provided it is created as an Always Free-eligible resource in the home region and total monthly usage remains within the allowance.

PAYG does create financial exposure if additional paid resources or usage are provisioned. In particular:
- Do not resize A1 beyond the Always Free allowance.
- Do not create non-Always-Free compute shapes, paid database services, paid networking, or other chargeable resources without explicit approval.
- Keep total block-volume usage within the 200 GB Always Free allowance; remember each A1 boot volume has a 47 GB minimum.
- Check that each resource is explicitly marked Always Free eligible and inspect actual usage/billing after provisioning.
- Use compartment quotas and restrictive IAM policies as preventive controls where supported. Configure budget alerts as monitoring, not as a hard spending cap; alerts alone do not guarantee that charges cannot occur.
- Keep paid fallback infrastructure disabled in Terraform by default. Require explicit approval for any resource that could exceed Always Free limits.

**Architecture decision:** retain OCI Always Free A1 as the target compute shape. Document account upgrade to PAYG as an optional operator decision if Always Free capacity blocks initial provisioning. The deployment must remain $0-capable on the Always Free resource set and must not silently fall back to paid compute. PAYG account status is not itself an instruction to deploy paid resources.

