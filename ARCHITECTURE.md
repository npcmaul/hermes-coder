# System Architecture and Control Flow

This document defines the architectural layers, trust boundaries, component contracts, and operational control flow of `hermes-coder` v1.0.0.
Every file listed below maps directly to an executable script, profile artifact, skill, or template in this repository.

---

## 1. Architectural Principles

1. **Strict Coding-Only Isolation:** Hermes Agent on this workstation is locked to the `coder` sticky default profile (`hermes profile use coder`), keeping general assistant and `pstack` workflows cleanly separated in `agent-stack` / OpenBot.
2. **Decoupled Persistent Coordinator:** Hermes `coder` owns long-lived session context, Kanban coordination, and verification discipline while delegating raw code generation to swappable coding CLIs (`agy` primary; `codex`, `opencode`, `copilot` fallbacks).
3. **Obsidian Second Brain as Shared Knowledge SSoT:** Rather than duplicating cross-project memory across tools, `coder` connects directly over stdio to the local `second-brain-engine` MCP server (`9` guarded FastMCP tools, SQLite FTS5, `$0` billing).
4. **Hardened Container Execution Within 15 GiB RAM:** Terminal execution targets a persistent Docker sandbox capped at `3584 MB` RAM, `2` CPUs, `1g` `/dev/shm`, `--pids-limit=256`, zero host cwd auto-mount, and zero forwarded host env variables.
5. **Local-Only Zero-Billing Verification:** A 4-layer local verification skill (`hermes verify`, static/hygiene, unit, live API, headless Playwright E2E) plus a GitHub Actions PR gate template replaces credit-limited cloud testing without degrading test coverage.
6. **Non-Destructive Reproducible Sync:** `scripts/install.sh` symlinks `SOUL.md` and `GUIDEBOOK.md`, copies the three custom skill directories (`cp -a`) so Hermes's Docker safe-skills bundler does not skip symlinked skills, and merges `terminal:` + `mcp_servers.second-brain` into `config.yaml` while preserving the user's chosen `model:` block and never touching `.env` or runtime databases.

---

## 2. Five-Layer Decomposition

| Layer | Name | Source of Truth in Repo | Sync / Runtime Target | Key Invariants |
|---|---|---|---|---|
| **L0** | **Runtime & Sandbox** | [profile/config.template.yaml](profile/config.template.yaml) | `~/.hermes/profiles/coder/config.yaml` + Docker sandbox | `terminal.backend: docker`, `3584 MB` RAM cap, `2` CPU, `1g` `/dev/shm`, `docker_mount_cwd_to_workspace: false`, `docker_forward_env: []`, `--pids-limit=256` |
| **L1** | **Coding-Only Identity** | [profile/SOUL.md](profile/SOUL.md) | `~/.hermes/profiles/coder/SOUL.md` (`◆coder` sticky default) | Slot #1 system prompt strictly scoped to software engineering; project details stay in repo `AGENTS.md` |
| **L2** | **Knowledge Companion** | [skills/second-brain-wiki/SKILL.md](skills/second-brain-wiki/SKILL.md) + `mcp_servers.second-brain` | Local `second-brain-engine` stdio MCP server | `9` guarded tools (`read_note`, `read_section`, `search_notes`, `get_context_pack`, `list_context_packs`, `write_memory`, `update_memory`, `write_note`, `update_note`); fail-closed vault rules |
| **L3** | **Delegation & Verification Skills** | [skills/agy-coder-delegation/SKILL.md](skills/agy-coder-delegation/SKILL.md), [skills/local-e2e-verification/SKILL.md](skills/local-e2e-verification/SKILL.md) | `~/.hermes/profiles/coder/skills/` | `agy` primary; `codex`/`opencode`/`copilot` lightweight non-frontier fallbacks; 4-layer local verification; `MAX_RETRIES=3`; anti-cheating |
| **L4** | **Orchestration & CI Gate** | [templates/pr-verification.yml](templates/pr-verification.yml), [docs/GUIDEBOOK.md](docs/GUIDEBOOK.md) | `~/.hermes/kanban.db`, `~/.hermes/GUIDEBOOK.md`, `<target-repo>/.github/workflows/pr-verification.yml` | Shared Kanban SQLite board (`--max 1` RAM-safe dispatch, evidence-enforced completion); zero-billing GitHub Actions PR gate |

---

## 3. Component Contracts

| Component | Path | Inputs | Outputs / Side Effects | Failure Mode |
|---|---|---|---|---|
| **Idempotent Installer** | [scripts/install.sh](scripts/install.sh) | `profile/`, `skills/`, `docs/`, optional `$SECOND_BRAIN_ROOT` | Ensures `coder` profile and sticky default, symlinks `SOUL.md`/3 skills/`GUIDEBOOK.md`, merges `terminal:` + `second-brain` MCP into `config.yaml`, runs `kanban init` and `config check` | Non-zero exit (`set -euo pipefail`) if `hermes` is missing or config validation fails |
| **Hygiene Gate** | [scripts/verify-hygiene.sh](scripts/verify-hygiene.sh) | `<repo-path>` | Checks `git diff --check`, sensitive files, anti-cheat markers, raw secrets, zero hardcoded `/home/<user>` paths, and zero em/en dashes in Markdown | Exit `2` on any violation; exit `0` on `PASS` |
| **Empirical Smoke Benchmark** | [scripts/smoke-test-benchmark.sh](scripts/smoke-test-benchmark.sh) | Live Hermes `coder` profile, `second-brain` MCP, `kanban.db`, and repo hygiene | Runs 17 weighted checks across 5 categories (`100` pts total) including live `second-brain` MCP 9-tool discovery and live Kanban `create -> complete -> archive` | Exit `1` if score `< 100` |
| **PR Gate Template** | [templates/pr-verification.yml](templates/pr-verification.yml) | Target web/Node repository | Runs lint, typecheck, unit tests, Playwright Chromium E2E, and failure trace upload on every Pull Request | Fails PR check on any gate error; zero third-party credits |

---

## 4. Trust Boundaries and Runtime Separation

- **Inside Repository (`hermes-coder`):** Portable templates, `SOUL.md`, skills, CI workflow template, scripts, and documentation with zero hardcoded user paths and zero secrets.
- **Inside Host Runtime (`~/.hermes/`):** Isolated `coder` profile state, provider `.env` / `auth.json`, `state.db`, `kanban.db`, and the Nous Research `hermes-agent` checkout.
- **Inside External Companion Repos:** `second-brain-engine` (private Obsidian vault + FTS5 MCP server) and `agent-stack` (`pstack` + OpenBot for general/pstack tasks).
- **Host Prerequisites Outside Script Scope:** Docker socket group membership (`sudo usermod -aG docker "$USER"`) and interactive LLM provider login (`coder setup`) remain explicit human-operated steps.
