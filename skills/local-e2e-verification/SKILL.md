---
name: local-e2e-verification
description: "Zero-billing, local-only automated verification layer (Unit + API + Headless Playwright E2E + GitHub Actions PR gate) that mirrors TestSprite 4.0 without cloud credit limits."
version: 1.0.0
author: Local Coder Profile
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [Testing, E2E, Playwright, Vitest, Pytest, CI, Zero-Billing, Verification]
    related_skills: [test-driven-development, dogfood, github, agy-coder-delegation, second-brain-wiki]
---

# Local-Only Automated Verification (Zero-Billing TestSprite Equivalent)

Run full-stack verification locally inside the Docker sandbox (or workspace) with zero cloud credits, zero external latency, and full parity with PR CI gates.

## Verification Pipeline (4 Layers)

Run layers in order from fastest to slowest (fail fast):

1. **Static & Hygiene Gate:**
   - Linter / typecheck (`tsc --noEmit`, `ruff check`, etc.)
   - `git diff --check`
   - Secret & anti-cheat check (no `.env` staged, no deleted tests, no `skip`/`xfail` added to hide failures).

2. **Unit & Integration Tests:**
   - JS/TS: `npx vitest run --reporter=verbose` or `npm test`
   - Python: `pytest -q`

3. **API & Contract Verification (Live Local Server):**
   - Start the local server in the background on an ephemeral/local port and wait for healthcheck.
   - Execute deterministic HTTP assertions (status codes, JSON schema/fields, error paths, auth boundaries) via `curl` / `pytest` / `vitest`.
   - Always tear down the background server in a `trap` so no zombie process remains.

4. **Headless Browser E2E (Playwright inside Docker `/dev/shm=1g`):**
   - Generate or update focused Playwright specs (`tests/e2e/*.spec.ts`) directly from the feature plan / acceptance criteria.
   - Run headless Chromium with trace & screenshot capture on failure:
     ```bash
     npx playwright test --reporter=list --trace=retain-on-failure
     ```
   - On failure: inspect exact console errors, network status, and trace/screenshot; fix root cause; re-run full suite.
   - Stop after `MAX_RETRIES=3` consecutive failures on the same gate and escalate raw logs.

## GitHub PR Auto-Test Gate (Zero-Billing CI Equivalent)

When a repository needs automated PR verification (replacing TestSprite GitHub PR checks), copy `templates/pr-verification.yml` to `.github/workflows/pr-verification.yml`:
- Trigger: `on: [pull_request]`
- Steps: checkout -> install deps -> static/typecheck -> unit + API tests -> `npx playwright install --with-deps chromium` -> `npx playwright test` -> upload `playwright-report/` artifact on failure.
- Uses standard GitHub Actions free runner minutes (zero third-party test credits).

## Reporting Contract

Every verification run must report:
- Exact command(s) executed
- Verdict: `PASS`, `FAIL`, or `BLOCKED`
- Failure artifact path (if any)
