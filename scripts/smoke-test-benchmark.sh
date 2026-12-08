#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HERMES_HOME="${HERMES_HOME:-$HOME/.hermes}"
PROFILE_NAME="${HERMES_CODER_PROFILE:-coder}"
PROFILE_DIR="$HERMES_HOME/profiles/$PROFILE_NAME"

SCORE=0
TOTAL=100

check() {
  local pts="$1"
  local label="$2"
  shift 2
  if "$@" >/dev/null 2>&1; then
    SCORE=$((SCORE + pts))
    printf "[PASS +%2d] %s\n" "$pts" "$label"
  else
    printf "[FAIL  0/%2d] %s\n" "$pts" "$label" >&2
  fi
}

echo "=== Hermes Coder Smoke Benchmark ==="

# Category 1: Runtime & Profile Isolation (20 pts)
check 5 "Hermes CLI installed and responds to --version" hermes --version
check 5 "Profile '$PROFILE_NAME' is sticky default" bash -c "hermes profile list | grep -q '◆$PROFILE_NAME'"
check 5 "SOUL.md symlinked to repository single source of truth" test "$(readlink -f "$PROFILE_DIR/SOUL.md")" = "$(readlink -f "$REPO_ROOT/profile/SOUL.md")"
check 5 "Wrapper alias '$PROFILE_NAME' executable on PATH" command -v "$PROFILE_NAME"

# Category 2: Hardened Docker Terminal Backend Config (20 pts)
check 4 "Hermes coder config check passes" hermes -p "$PROFILE_NAME" config check
check 4 "terminal.backend is set to docker" test "$(hermes -p "$PROFILE_NAME" config get terminal.backend)" = "docker"
check 4 "terminal.container_memory capped at 3584 MB" test "$(hermes -p "$PROFILE_NAME" config get terminal.container_memory)" = "3584"
check 4 "terminal.docker_shm_size is 1g (Chromium/Playwright safe)" test "$(hermes -p "$PROFILE_NAME" config get terminal.docker_shm_size)" = "1g"
check 4 "docker_mount_cwd_to_workspace is false and docker_forward_env is empty" bash -c "test \"\$(hermes -p '$PROFILE_NAME' config get terminal.docker_mount_cwd_to_workspace)\" = 'false' && test \"\$(hermes -p '$PROFILE_NAME' config get terminal.docker_forward_env)\" = '[]'"

# Category 3: Custom Skills Surface (20 pts)
# Must be real directories (not symlinks) because Hermes's Docker safe-skills bundler skips symlinks.
SKILLS_OUT="$(hermes -p "$PROFILE_NAME" skills list 2>&1 || true)"
check 7 "Skill 'agy-coder-delegation' enabled and copied (non-symlink) for Docker" bash -c "test -d '$PROFILE_DIR/skills/autonomous-ai-agents/agy-coder-delegation' && test ! -L '$PROFILE_DIR/skills/autonomous-ai-agents/agy-coder-delegation' && printf '%s\n' \"\$1\" | grep -q 'agy-coder-delegation.*enabled'" _ "$SKILLS_OUT"
check 7 "Skill 'local-e2e-verification' enabled and copied (non-symlink) for Docker" bash -c "test -d '$PROFILE_DIR/skills/software-development/local-e2e-verification' && test ! -L '$PROFILE_DIR/skills/software-development/local-e2e-verification' && printf '%s\n' \"\$1\" | grep -q 'local-e2e-verification.*enabled'" _ "$SKILLS_OUT"
check 6 "Skill 'second-brain-wiki' enabled and copied (non-symlink) for Docker" bash -c "test -d '$PROFILE_DIR/skills/note-taking/second-brain-wiki' && test ! -L '$PROFILE_DIR/skills/note-taking/second-brain-wiki' && printf '%s\n' \"\$1\" | grep -q 'second-brain-wiki.*enabled'" _ "$SKILLS_OUT"

# Category 4: Live Second Brain MCP Integration (20 pts)
MCP_TEST_OUT="$(hermes -p "$PROFILE_NAME" mcp test second-brain 2>&1 || true)"
check 10 "second-brain MCP server connects live over stdio" bash -c "printf '%s\n' \"\$1\" | grep -q 'Connected'" _ "$MCP_TEST_OUT"
check 10 "second-brain MCP exposes all 9 memory/wiki tools" bash -c "printf '%s\n' \"\$1\" | grep -q 'Tools discovered: 9'" _ "$MCP_TEST_OUT"

# Category 5: Kanban Lifecycle & Repo Hygiene (20 pts)
check 5 "Kanban DB exists and discovers coder assignee" bash -c "test -f '$HERMES_HOME/kanban.db' && hermes kanban assignees | grep -q '^coder'"
check 10 "Kanban live lifecycle (create -> complete --result -> archive)" bash -c '
  OUT="$(hermes kanban create "Benchmark smoke task" --assignee "'"$PROFILE_NAME"'" --max-retries 3 --json)"
  TID="$(printf "%s" "$OUT" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get(\"id\") or d.get(\"task\",{}).get(\"id\",\"\"))")"
  test -n "$TID"
  hermes kanban complete "$TID" --result "Smoke benchmark verified"
  hermes kanban archive "$TID"
'
check 5 "Repository hygiene gate passes" "$REPO_ROOT/scripts/verify-hygiene.sh" "$REPO_ROOT"

echo "------------------------------------"
echo "BENCHMARK SCORE: $SCORE / $TOTAL"
if [[ "$SCORE" -lt "$TOTAL" ]]; then
  exit 1
fi
