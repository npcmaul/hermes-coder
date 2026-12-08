---
name: agy-coder-delegation
description: "Delegate coding tasks primarily to Antigravity CLI (agy), with lightweight non-frontier fallbacks to codex, opencode, or copilot for small mechanical tasks."
version: 1.0.0
author: Local Coder Profile
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [Coding-Agent, Antigravity, agy, Codex, OpenCode, Copilot, Delegation]
    related_skills: [codex, github, local-e2e-verification, second-brain-wiki, test-driven-development]
---

# Coding Agent Delegation (`agy` Primary + Lightweight Fallbacks)

Use this skill whenever the `coder` profile delegates code implementation, refactoring, or build tasks to an external coding CLI instead of editing every file manually.

## Engine Selection Policy

1. **Primary Engine - `agy` (Antigravity CLI):**
   - Use for architecture, multi-file feature delivery, complex debugging, refactors, and review-critical work.
   - Planning (read-only):
     ```bash
     agy -p "<concrete task and file scope>" --mode plan --output-format text
     ```
   - Implementation (non-interactive):
     ```bash
     agy -p "<concrete task, acceptance criteria, and verification command>" --mode accept-edits --effort high --output-format text
     ```
   - Structured output (when parsing results programmatically):
     ```bash
     agy -p "<prompt>" --mode accept-edits --output-format json
     ```

2. **Lightweight Fallbacks (Small Building / Mechanical Tasks Without Frontier Models):**
   - Use ONLY for bounded, low-risk tasks: boilerplate scaffolding, single-file mechanical edits, small test stubs, formatting/lint fixes, or simple script generation.
   - **Codex CLI:**
     ```bash
     codex exec "<bounded task>"
     ```
   - **OpenCode CLI:**
     ```bash
     opencode run "<bounded task>"
     ```
   - **GitHub Copilot CLI:**
     ```bash
     copilot -p "<bounded task>"
     ```

## Mandatory Delegation Protocol

1. **Scope First:** Always specify target files, constraints, and the exact verification command in the delegated prompt.
2. **Never Trust Exit Code Alone:** After the delegated CLI returns, run `git status -s` and `git diff --stat` to inspect every changed file.
3. **Verify Independently:** Run the real build/test command (or `local-e2e-verification`) yourself and verify `PASS` against the live artifact.
4. **Circuit Breaker (`MAX_RETRIES=3`):** If the same delegation or verification gate fails 3 consecutive times, stop and escalate the raw error output to the user.
5. **Hygiene:** Never let a delegated agent weaken assertions, delete tests, add skip markers, or commit `.env` / credential files.
