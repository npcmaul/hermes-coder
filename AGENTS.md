# Repository Contract (`hermes-coder`)

This repository is the single source of truth for the isolated Hermes Agent `coder` profile, local delegation/verification/Second Brain skills, GitHub PR gate template, and reproducible sync/validation scripts.

## Invariants
- Keep Hermes strictly scoped as a dedicated coding assistant (`coder` sticky default); general assistant and `pstack` workflows stay in `agent-stack` / OpenBot.
- Never commit `.env`, `auth.json`, `state.db`, `kanban.db`, API tokens, private keys, or hardcoded local user paths (`/home/<user>`).
- Use `$HOME` or `~` in every committed template, script, and doc.
- Use plain dashes (`-`, never em dashes) and one sentence per line in long Markdown files.
- Keep commits clean (no agent attribution or `Co-Authored-By` trailers).
- Run `./scripts/smoke-test-benchmark.sh` and `./scripts/verify-hygiene.sh` before committing or pushing.
