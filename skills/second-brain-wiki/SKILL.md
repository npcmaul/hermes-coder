---
name: second-brain-wiki
description: "Query and persist architecture decisions, context packs, and engineering lessons in the local Obsidian Second Brain MCP server (bi-temporal SQLite FTS5, zero-billing)."
version: 1.0.0
author: Local Coder Profile
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [Second-Brain, Obsidian, LLM-Wiki, MCP, Memory, Architecture]
    related_skills: [agy-coder-delegation, local-e2e-verification, github]
---

# Second Brain MCP (Obsidian LLM Wiki Companion)

Use the connected `second-brain` MCP server (`second-brain-engine`) as the durable project knowledge and architecture decision layer alongside Hermes `coder` sessions.

## When to Call Second Brain Tools

1. **Before `/plan` or Architectural Changes:**
   - Call `list_context_packs` and `get_context_pack` to load compact, token-budgeted project context instead of reading entire folders.
   - Call `search_notes` for prior decisions, trade-offs, and invariants (default retrieval automatically suppresses `status: superseded` and `archived` notes).
   - Call `read_section` or `read_note` only on specific hits needed for the current task.

2. **After Verified Delivery or Major Decisions:**
   - Record durable engineering lessons, resolved root causes, or architectural decisions via `write_memory` or `update_memory` (always supply `expected_hash` when updating to preserve optimistic locking).
   - Keep notes concise, bi-temporal, and structured; never store raw secrets, `.env` values, or noisy command dumps.

## Guardrails

- Respect fail-closed vault boundaries (`00-inbox/**` read-denied, `99-system/**` write-denied).
- Prefer `search_notes` + `read_section` over reading large full notes to protect context budgets.
- Never duplicate repo-specific code details into `SOUL.md`; store project specs in repo `AGENTS.md` and cross-project decisions in `second-brain`.
