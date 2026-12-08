<div align="center">

# hermes-coder

**Isolated coding-only Hermes Agent stack (`coder` sticky default) with hardened Docker sandboxing, Obsidian Second Brain MCP, `agy`-first CLI delegation, Hermes Kanban, and zero-billing local E2E verification.**

[![Hermes Agent: v0.23.6](https://img.shields.io/badge/Hermes%20Agent-v0.23.6-blue.svg)](https://hermes-agent.nousresearch.com/)
[![Primary CLI: agy](https://img.shields.io/badge/Coding%20CLI-agy%20%2B%20codex%2Fopencode%2Fcopilot-0A66C2.svg)](skills/agy-coder-delegation/SKILL.md)
[![Memory: Second Brain MCP](https://img.shields.io/badge/Memory-Second%20Brain%20MCP%20(9%20tools)-2E8555.svg)](skills/second-brain-wiki/SKILL.md)
[![Testing: Local-Only Zero-Billing](https://img.shields.io/badge/Verification-Local%204--Layer%20%2B%20GH%20Actions-orange.svg)](skills/local-e2e-verification/SKILL.md)
[![Benchmark: 100/100 PASS](https://img.shields.io/badge/Smoke%20Benchmark-100%2F100%20PASS-brightgreen.svg)](scripts/smoke-test-benchmark.sh)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

[Purpose](#1-system-purpose-and-scope) · [Architecture](#2-five-layer-architecture) · [Workflow](#3-end-to-end-coding-workflow) · [Structure](#4-repository-structure) · [Validation](#5-empirical-validation-and-benchmark-scoreboard) · [Quickstart](#6-quickstart) · [Docs](#7-documentation-reading-order) · [References](#8-references-and-provenance)

</div>

This repository packages a reproducible, strictly isolated coding-assistant setup built on Nous Research's **Hermes Agent** for constrained Linux workstations (`15 GiB` RAM ceiling, strict zero-billing first).
It adapts the modular Hermes Coder workflow (profile isolation + Docker sandbox + coding CLI delegation + Kanban orchestration + Obsidian LLM Wiki + automated PR testing) while removing cloud test credit limits and cleanly separating coding duties in Hermes from general/`pstack` workflows in OpenBot.

---

## 1. System Purpose and Scope

### 1.1 Engineering Problems Addressed

1. **Coding Agent Churn:** Rebuilding memory, project context, and verification pipelines every time a new coding CLI ships wastes effort. Hermes `coder` serves as the durable coordinator and Kanban board while delegating raw code generation to swappable CLIs (`agy` primary; `codex`, `opencode`, `copilot` for small non-frontier tasks).
2. **Role Contamination Between Coding and General Chat:** Mixing general assistant prompts with engineering execution pollutes context and permissions. `scripts/install.sh` locks Hermes to `◆coder` (`hermes profile use coder`), isolating Hermes strictly for coding while OpenBot handles `pstack` and general tasks.
3. **Session Amnesia Across Repositories:** Starting coding sessions cold causes repeated architecture rediscovery. Connecting the local `second-brain` MCP server (`second-brain-engine`) gives `coder` sub-millisecond, bi-temporal access to curated Obsidian context packs and decisions at `$0` API cost.
4. **Unsafe Host Execution Under 15 GiB RAM:** Running autonomous shell commands directly on the host risks destructive side effects, while default `5 GB` containers exhaust memory alongside desktop GUIs. `profile/config.template.yaml` configures a persistent hardened Docker backend (`3584 MB` RAM, `2` CPU, `1g` `/dev/shm`, `docker_mount_cwd_to_workspace: false`, `docker_forward_env: []`, `--pids-limit=256`).
5. **Cloud Testing Credit Ceilings:** Credit-capped SaaS test runners degrade once monthly free quotas run out. `skills/local-e2e-verification/SKILL.md` and `templates/pr-verification.yml` implement a 4-layer local verification pipeline (`hermes verify`, static/hygiene, unit, live API, headless Playwright E2E) plus a zero-billing GitHub Actions PR gate.

### 1.2 System Boundaries

- **Inside System Boundary:** `coder` profile `SOUL.md`, portable Docker + `second-brain` MCP config template, three custom skills (`agy-coder-delegation`, `local-e2e-verification`, `second-brain-wiki`), GitHub Actions PR gate template, idempotent sync script (`scripts/install.sh`), pre-push hygiene gate (`scripts/verify-hygiene.sh`), live 100-point smoke benchmark (`scripts/smoke-test-benchmark.sh`), and full operational docs.
- **Outside System Boundary:** Runtime secrets and databases (`~/.hermes/**/.env`, `auth.json`, `state.db`, `kanban.db`), upstream `NousResearch/hermes-agent` source code, private Obsidian vault contents, host Docker daemon group provisioning (`sudo`), interactive LLM provider auth (`coder setup`), and `agent-stack` (`pstack` + OpenBot).

---

## 2. Five-Layer Architecture

Full component contracts and trust boundaries live in [ARCHITECTURE.md](ARCHITECTURE.md).

| Layer | Repository SSoT | Sync / Runtime Target | Responsibility |
|---|---|---|---|
| **L0: Sandbox & Runtime** | [profile/config.template.yaml](profile/config.template.yaml) | `~/.hermes/profiles/coder/config.yaml` | Hardened persistent Docker sandbox (`3584 MB` RAM, `1g` `/dev/shm`, `--pids-limit=256`, zero host env leak) |
| **L1: Coding Identity** | [profile/SOUL.md](profile/SOUL.md) | `~/.hermes/profiles/coder/SOUL.md` (`◆coder` sticky default) | Coding-only coordinator persona, 6-step control loop, anti-cheating, `MAX_RETRIES=3` circuit breaker |
| **L2: Second Brain Wiki** | [skills/second-brain-wiki/SKILL.md](skills/second-brain-wiki/SKILL.md) | `second-brain` stdio MCP (`9` tools) | Recall context packs and active bi-temporal decisions before `/plan`; persist verified lessons afterward |
| **L3: Execution & Testing Skills** | [skills/agy-coder-delegation/SKILL.md](skills/agy-coder-delegation/SKILL.md), [skills/local-e2e-verification/SKILL.md](skills/local-e2e-verification/SKILL.md) | `~/.hermes/profiles/coder/skills/` | Delegate heavy builds to `agy` (lightweight tasks to `codex`/`opencode`/`copilot`); enforce 4-layer local verification |
| **L4: Kanban & PR Gate** | [templates/pr-verification.yml](templates/pr-verification.yml), [docs/GUIDEBOOK.md](docs/GUIDEBOOK.md) | `~/.hermes/kanban.db`, `~/.hermes/GUIDEBOOK.md`, repo CI | Multi-task Kanban board with evidence-enforced completion and zero-billing GitHub PR verification |

---

## 3. End-to-End Coding Workflow

```text
[1. Recall]   second-brain MCP (get_context_pack, search_notes)
                  |
                  v
[2. Plan]     Hermes `coder` (/plan read-only exploration -> human approval)
                  |
                  v
[3. Track]    Hermes Kanban (boards -> create/decompose -> dispatch --max 1)
                  |
                  v
[4. Build]    Hardened Docker Sandbox -> agy (primary) | codex/opencode/copilot (lightweight)
                  |
                  v
[5. Verify]   hermes verify + 4-Layer Local Stack (Static -> Unit -> Live API -> Playwright E2E)
                  |  (Circuit breaker: stop & escalate after MAX_RETRIES=3)
                  v
[6. Ship]     second-brain write_memory -> clean feature branch -> gh pr create -> GH Actions PR Gate -> Human Merge
```

---

## 4. Repository Structure

```text
hermes-coder/
├── AGENTS.md                         # Repository-local agent invariants
├── ARCHITECTURE.md                   # Five-layer architecture, contracts, trust boundaries
├── CHANGELOG.md                      # Release history
├── LICENSE                           # MIT license
├── README.md                         # System overview, workflow, validation, quickstart
├── docs/
│   └── GUIDEBOOK.md                  # Comprehensive Indonesian operational guidebook
├── profile/
│   ├── SOUL.md                       # Coding-only Hermes `coder` system identity
│   └── config.template.yaml          # Portable Docker + Second Brain MCP config baseline
├── scripts/
│   ├── install.sh                    # Idempotent sync to ~/.hermes/profiles/coder
│   ├── smoke-test-benchmark.sh       # 100-point live verification benchmark (5 categories)
│   └── verify-hygiene.sh             # Pre-push secret, anti-cheat, path, and dash gate
├── skills/
│   ├── agy-coder-delegation/SKILL.md # agy primary + codex/opencode/copilot fallback policy
│   ├── local-e2e-verification/SKILL.md # 4-layer local zero-billing verification pipeline
│   └── second-brain-wiki/SKILL.md    # Obsidian Second Brain MCP recall/persist workflow
└── templates/
    └── pr-verification.yml           # Zero-billing GitHub Actions PR verification workflow
```

---

## 5. Empirical Validation and Benchmark Scoreboard

All automated checks below run against the real live Hermes `v0.23.6` runtime via `./scripts/smoke-test-benchmark.sh` and `./scripts/verify-hygiene.sh`.

| Category | Checks Covered | Weight | Status |
|---|---|---:|---|
| **1. Runtime & Profile Isolation** | `hermes --version`, `◆coder` sticky default, `SOUL.md` symlink SSoT, `coder` CLI alias | `20 / 20` | **PASS** |
| **2. Hardened Docker Config** | `config check`, `backend=docker`, `container_memory=3584`, `docker_shm_size=1g`, `docker_mount_cwd_to_workspace=false`, `docker_forward_env=[]` | `20 / 20` | **PASS** |
| **3. Custom Skills Surface** | `agy-coder-delegation`, `local-e2e-verification`, and `second-brain-wiki` enabled in `hermes -p coder skills list` | `20 / 20` | **PASS** |
| **4. Live Second Brain MCP** | Live stdio connection via `hermes -p coder mcp test second-brain` and discovery of all `9` tools | `20 / 20` | **PASS** |
| **5. Kanban Lifecycle & Hygiene** | `kanban.db` + `coder` assignee, live `create -> complete --result -> archive`, zero-secret / zero-path-leak hygiene gate | `20 / 20` | **PASS** |
| **Total Automated Score** | **17 weighted checks** | **`100 / 100`** | **PASS** |

### Live Runtime Verification Evidence (`VERIFIED`)

- **Hardened Docker Sandbox Execution (`PASS`):** Executed live via Hermes `terminal_tool` inside `nousresearch/hermes-sandbox:desktop` (`exit_code: 0`, `Node v26.14.0`, `Python 3.13.18`, `/dev/shm = 1.0G`, cgroup `memory.max = 3758096384` bytes = `3584 MB`, `pids.max = 256`, and all `3` custom skills mounted read-only under `/root/.hermes/skills/`).
- **Live Second Brain MCP (`PASS`):** Verified via `hermes -p coder mcp test second-brain` (`Connected`, `9/9` tools discovered over stdio).
- **Omarchy Host Note:** After enabling sudoless Docker via `omarchy-setup-security-sudoless-docker`, reboot once so existing desktop GUI sessions inherit the `docker` group; pre-pull `nousresearch/hermes-sandbox:desktop` once so cold pulls do not hit Hermes's `60s` cgroup probe timeout.
- **Zero-Billing Coordinator Provider Note:** `openai-codex` (`gpt-6-luna`) is configured; add a free backup provider (`Google AI Studio` free API key or `qwen-oauth`) via `hermes -p coder fallback` so rate-limit windows (`HTTP 429`) never stall Kanban dispatch.

---

## 6. Quickstart

### Prerequisites

1. Install **Hermes Agent** (`v0.23.6+`) with Desktop support:
   ```bash
   curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash -s -- --non-interactive --include-desktop --no-gateway-service
   ```
2. Optional (recommended): install local [second-brain-engine](https://github.com/npcmaul/second-brain-engine) at `~/Projects/github/npcmaul/second-brain-engine` so `scripts/install.sh` auto-wires `mcp_servers.second-brain`.

### Sync, Validate, and Launch

```bash
git clone https://github.com/npcmaul/hermes-coder.git ~/Projects/github/npcmaul/hermes-coder
cd ~/Projects/github/npcmaul/hermes-coder

# 1. Sync profile, skills, hardened Docker config, second-brain MCP, and guidebook
./scripts/install.sh

# 2. Run empirical smoke benchmark and hygiene gate
./scripts/smoke-test-benchmark.sh
./scripts/verify-hygiene.sh

# 3. One-time host prerequisites (if not completed yet)
omarchy-setup-security-sudoless-docker   # Omarchy native sudoless Docker setup (reboot 1x to apply to desktop)
docker pull nousresearch/hermes-sandbox:desktop   # Pre-pull once to avoid 60s probe / 120s run timeouts
hermes -p coder model                    # Recommended zero-billing: openai-codex -> gpt-6-luna (base 272K)
hermes -p coder fallback                 # Recommended backup: Google AI Studio (free key) or qwen-oauth

# 4. Launch Hermes Desktop (fast launch without rebuilding Electron) or lightweight dashboard
hermes desktop --skip-build
# or low-RAM web UI at http://127.0.0.1:9119:
hermes dashboard --skip-build
```

---

## 7. Documentation Reading Order

1. [README.md](README.md) - System purpose, architecture summary, empirical scoreboard, and quickstart.
2. [ARCHITECTURE.md](ARCHITECTURE.md) - Layered design, component contracts, and trust boundaries.
3. [docs/GUIDEBOOK.md](docs/GUIDEBOOK.md) - Full step-by-step operational guidebook (Indonesian), RAM budget matrix, Kanban playbook, troubleshooting, and verified `v0.23.6` cheat sheet.
4. [skills/agy-coder-delegation/SKILL.md](skills/agy-coder-delegation/SKILL.md), [skills/local-e2e-verification/SKILL.md](skills/local-e2e-verification/SKILL.md), [skills/second-brain-wiki/SKILL.md](skills/second-brain-wiki/SKILL.md) - Active runtime skill contracts.

---

## 8. References and Provenance

- **Hermes Agent:** [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent) (`v0.23.6`, official docs at [hermes-agent.nousresearch.com](https://hermes-agent.nousresearch.com/)).
- **Workflow Inspiration:** Wanderloots - *"The Last Coding Agent You'll Need? How I Give Hermes Coding Powers"* (`BDdy1MamCfE`), adapted for `agy` + lightweight fallbacks and zero-billing local verification.
- **Knowledge Companion:** [npcmaul/second-brain-engine](https://github.com/npcmaul/second-brain-engine) (Apache-2.0 bi-temporal Obsidian Markdown MCP server).
- **Sibling Execution Stack:** [npcmaul/agent-stack](https://github.com/npcmaul/agent-stack) (`backnotprop/pstack` + OpenBot for `pstack` and general assistant workflows).
