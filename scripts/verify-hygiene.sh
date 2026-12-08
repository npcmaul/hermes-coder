#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
FAILURES=0

fail() {
  echo "[FAIL] $1" >&2
  FAILURES=$((FAILURES + 1))
}

pass() {
  echo "[PASS] $1"
}

if git -C "$TARGET_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  # 1. Whitespace and merge conflict markers
  if git -C "$TARGET_DIR" diff --check >/dev/null 2>&1 && git -C "$TARGET_DIR" diff --cached --check >/dev/null 2>&1; then
    pass "No whitespace errors or merge conflict markers"
  else
    fail "Whitespace errors or merge conflict markers found in git diff"
  fi

  # 2. Sensitive files tracked or untracked
  SENSITIVE_FILES="$(git -C "$TARGET_DIR" ls-files --cached --others --exclude-standard | grep -E '(^|/)\.env(\.|$)|\.pem$|\.key$|id_rsa|id_ed25519|credentials\.json|auth\.json|(state|kanban|openbot)\.db' || true)"
  if [[ -z "$SENSITIVE_FILES" ]]; then
    pass "No sensitive credential/key/env/db files tracked or untracked"
  else
    fail "Sensitive files detected: $SENSITIVE_FILES"
  fi

  # 3. Anti-cheating markers in code diffs
  CODE_DIFF_ADDED="$((git -C "$TARGET_DIR" diff -U0 -- . ':!*.md' ':!scripts/verify-hygiene.sh'; git -C "$TARGET_DIR" diff --cached -U0 -- . ':!*.md' ':!scripts/verify-hygiene.sh') | grep -E '^\+[^+]' || true)"
  CHEAT_HITS="$(printf '%s\n' "$CODE_DIFF_ADDED" | grep -E 'pytest\.mark\.(skip|xfail)|@unittest\.skip|it\.skip\(|test\.skip\(|describe\.skip\(|assert\s+True\b' || true)"
  if [[ -z "$CHEAT_HITS" ]]; then
    pass "No anti-cheating markers added in code diff"
  else
    fail "Anti-cheating violation in diff: $CHEAT_HITS"
  fi

  # 4. High-confidence raw secret patterns across repository files
  SECRET_HITS="$(grep -rnE '(AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{36}|sk-[A-Za-z0-9]{20,}|BEGIN (RSA|OPENSSH|EC) PRIVATE KEY)' "$TARGET_DIR" --exclude-dir=.git --exclude=verify-hygiene.sh || true)"
  if [[ -z "$SECRET_HITS" ]]; then
    pass "No raw secret/key patterns found"
  else
    fail "Potential raw secret pattern detected"
  fi
else
  echo "[INFO] Not a Git repository: $TARGET_DIR (running static scans only)"
fi

# 5. Zero hardcoded personal /home/<user> path leaks (allow generic placeholder /home/<user>)
HOME_LEAKS="$(grep -rnE '/home/[a-zA-Z0-9._-]+' "$TARGET_DIR" --exclude-dir=.git --exclude=verify-hygiene.sh || true)"
if [[ -z "$HOME_LEAKS" ]]; then
  pass "Zero hardcoded personal /home/<user> paths"
else
  fail "Hardcoded local home path leak found: $HOME_LEAKS"
fi

# 6. Zero em dashes or en dashes in Markdown files
MD_DASH_HITS="$(grep -rnE '—|–' "$TARGET_DIR" --include='*.md' || true)"
if [[ -z "$MD_DASH_HITS" ]]; then
  pass "Zero em/en dashes in Markdown documentation"
else
  fail "Non-plain dash found in Markdown: $MD_DASH_HITS"
fi

if [[ "$FAILURES" -gt 0 ]]; then
  echo "HYGIENE GATE: FAIL ($FAILURES issue(s))" >&2
  exit 2
fi

echo "HYGIENE GATE: PASS"
