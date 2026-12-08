#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HERMES_HOME="${HERMES_HOME:-$HOME/.hermes}"
PROFILE_NAME="${HERMES_CODER_PROFILE:-coder}"
PROFILE_DIR="$HERMES_HOME/profiles/$PROFILE_NAME"
SECOND_BRAIN_ROOT="${SECOND_BRAIN_ROOT:-$HOME/Projects/github/npcmaul/second-brain-engine}"
SECOND_BRAIN_BIN="${SECOND_BRAIN_BIN:-$SECOND_BRAIN_ROOT/.venv/bin/mcp-memory}"
SECOND_BRAIN_REGISTRY="${SECOND_BRAIN_REGISTRY:-$SECOND_BRAIN_ROOT/memory-mcp-server.yaml}"

PROFILE_DESC="Dedicated software engineering coordinator (Hermes sticky default). Recalls context via second-brain MCP, plans features, orchestrates Kanban tasks, delegates heavy coding to agy (with codex/opencode/copilot fallbacks for lightweight tasks), runs local-only 4-layer verification in a hardened Docker sandbox, and manages GitHub PRs."

if ! command -v hermes >/dev/null 2>&1; then
  echo "[FAIL] 'hermes' binary not found on PATH. Install Hermes Agent first:" >&2
  echo "       curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash -s -- --non-interactive --include-desktop --no-gateway-service" >&2
  exit 1
fi

echo "==> 1. Ensuring profile '$PROFILE_NAME' exists and is sticky default"
if [[ ! -d "$PROFILE_DIR" ]]; then
  hermes profile create "$PROFILE_NAME" --description "$PROFILE_DESC"
else
  hermes profile describe "$PROFILE_NAME" --text "$PROFILE_DESC" >/dev/null
fi
hermes profile use "$PROFILE_NAME" >/dev/null

if [[ -w "$HOME/.local/bin" ]] && [[ ! -x "$HOME/.local/bin/$PROFILE_NAME" ]]; then
  hermes profile alias "$PROFILE_NAME" >/dev/null || true
fi

echo "==> 2. Syncing SOUL.md, custom skills (copied for Docker mount safety), and GUIDEBOOK.md"
ln -sfn "$REPO_ROOT/profile/SOUL.md" "$PROFILE_DIR/SOUL.md"

mkdir -p "$PROFILE_DIR/skills/autonomous-ai-agents"
mkdir -p "$PROFILE_DIR/skills/software-development"
mkdir -p "$PROFILE_DIR/skills/note-taking"

sync_skill_dir() {
  local src="$1"
  local dst="$2"
  if [[ -L "$dst" ]]; then
    rm -f "$dst"
  elif [[ -d "$dst" ]]; then
    rm -rf "$dst"
  fi
  mkdir -p "$dst"
  cp -a "$src/." "$dst/"
}

sync_skill_dir "$REPO_ROOT/skills/agy-coder-delegation" "$PROFILE_DIR/skills/autonomous-ai-agents/agy-coder-delegation"
sync_skill_dir "$REPO_ROOT/skills/local-e2e-verification" "$PROFILE_DIR/skills/software-development/local-e2e-verification"
sync_skill_dir "$REPO_ROOT/skills/second-brain-wiki" "$PROFILE_DIR/skills/note-taking/second-brain-wiki"

if [[ -f "$REPO_ROOT/docs/GUIDEBOOK.md" ]]; then
  ln -sfn "$REPO_ROOT/docs/GUIDEBOOK.md" "$HERMES_HOME/GUIDEBOOK.md"
fi

echo "==> 3. Merging hardened Docker backend and second-brain MCP into config.yaml"
HERMES_PY="$HERMES_HOME/hermes-agent/.venv/bin/python"
if [[ ! -x "$HERMES_PY" ]]; then
  HERMES_PY="$(command -v python3)"
fi

"$HERMES_PY" - "$PROFILE_DIR/config.yaml" "$REPO_ROOT/profile/config.template.yaml" "$SECOND_BRAIN_BIN" "$SECOND_BRAIN_REGISTRY" <<'PY'
import pathlib
import sys
import yaml

cfg_path = pathlib.Path(sys.argv[1])
tpl_path = pathlib.Path(sys.argv[2])
sb_bin = pathlib.Path(sys.argv[3])
sb_reg = pathlib.Path(sys.argv[4])

existing = yaml.safe_load(cfg_path.read_text(encoding="utf-8")) if cfg_path.exists() else {}
if not isinstance(existing, dict):
    existing = {}

tpl_raw = tpl_path.read_text(encoding="utf-8")
tpl_raw = tpl_raw.replace("__SECOND_BRAIN_BIN__", str(sb_bin))
tpl_raw = tpl_raw.replace("__SECOND_BRAIN_REGISTRY__", str(sb_reg))
template = yaml.safe_load(tpl_raw)

# Merge terminal settings while preserving user's model selection and other keys
existing["terminal"] = template["terminal"]

# Wire second-brain MCP when local engine binary + registry exist
mcp_servers = existing.get("mcp_servers")
if not isinstance(mcp_servers, dict):
    mcp_servers = {}

if sb_bin.is_file() and sb_reg.is_file():
    mcp_servers["second-brain"] = template["mcp_servers"]["second-brain"]
    existing["mcp_servers"] = mcp_servers
    print(f"    [OK] Wired second-brain MCP ({sb_bin})")
else:
    print(f"    [WARN] second-brain-engine not found at {sb_bin}; skipping second-brain MCP entry")

cfg_path.write_text(yaml.safe_dump(existing, sort_keys=False), encoding="utf-8")
PY

echo "==> 4. Initializing shared Kanban DB (idempotent)"
hermes kanban init >/dev/null

echo "==> 5. Running quick config validation"
hermes -p "$PROFILE_NAME" config check >/dev/null

echo "INSTALL COMPLETE: Hermes profile '$PROFILE_NAME' synced from $REPO_ROOT"
