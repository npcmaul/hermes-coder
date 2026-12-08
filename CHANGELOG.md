# Changelog

All notable changes to `hermes-coder` are documented in this file.

## [1.0.0] - 2026-12-08

### Added
- Dedicated Hermes `coder` profile single source of truth ([profile/SOUL.md](profile/SOUL.md) and [profile/config.template.yaml](profile/config.template.yaml)) locked as Hermes sticky default (`hermes profile use coder`).
- Hardened Docker terminal backend config (`3584 MB` RAM cap, `2` CPU, `1g` `/dev/shm`, `docker_mount_cwd_to_workspace: false`, `docker_forward_env: []`, `--pids-limit=256`).
- Live `second-brain` stdio MCP integration (`9` Guarded FastMCP tools from `second-brain-engine`) plus [skills/second-brain-wiki/SKILL.md](skills/second-brain-wiki/SKILL.md).
- Coding CLI delegation skill [skills/agy-coder-delegation/SKILL.md](skills/agy-coder-delegation/SKILL.md) (`agy` primary; `codex`, `opencode`, `copilot` lightweight non-frontier fallbacks).
- Local-only zero-billing 4-layer verification skill [skills/local-e2e-verification/SKILL.md](skills/local-e2e-verification/SKILL.md) and GitHub Actions PR gate template [templates/pr-verification.yml](templates/pr-verification.yml).
- Reproducible installer [scripts/install.sh](scripts/install.sh), deterministic pre-push hygiene gate [scripts/verify-hygiene.sh](scripts/verify-hygiene.sh), and 100-point live smoke benchmark [scripts/smoke-test-benchmark.sh](scripts/smoke-test-benchmark.sh).
- Comprehensive Indonesian operational guidebook [docs/GUIDEBOOK.md](docs/GUIDEBOOK.md) and layered [ARCHITECTURE.md](ARCHITECTURE.md).
