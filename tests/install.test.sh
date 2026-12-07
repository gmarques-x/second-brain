#!/usr/bin/env bash
# Sandboxed integration tests for second-brain/install.sh and bin/second-brain-doctor.
# Uses a temporary $HOME and temporary repo copy — NEVER touches live user configs or vaults.
set -euo pipefail

SRC_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

FAILS=0
pass() { printf '  ✓ %s\n' "$1"; }
fail() { FAILS=$((FAILS + 1)); printf '  ✗ FAIL: %s\n' "$1" >&2; }

assert_eq() {
  if [ "$1" = "$2" ]; then pass "$3"; else fail "$3 (got [$1], expected [$2])"; fi
}
assert_exists() {
  if [ -e "$1" ]; then pass "$2"; else fail "$2 (missing: $1)"; fi
}
assert_not_exists() {
  if [ ! -e "$1" ] && [ ! -L "$1" ]; then pass "$2"; else fail "$2 (unexpectedly exists: $1)"; fi
}
assert_symlink_to() {
  if [ -L "$1" ] && [ "$1" -ef "$2" ]; then pass "$3"; else fail "$3 ($1 does not resolve to $2)"; fi
}
assert_contains() {
  if grep -qF "$2" "$1" 2>/dev/null; then pass "$3"; else fail "$3 (missing [$2] in $1)"; fi
}
assert_not_contains() {
  if ! grep -qF "$2" "$1" 2>/dev/null; then pass "$3"; else fail "$3 (unexpected [$2] in $1)"; fi
}

# Copy repo into sandbox (so tests never leave a `vault` symlink in the real repo)
FAKE_HOME="$TMP/home"
REPO="$FAKE_HOME/Developer/second-brain"
mkdir -p "$REPO"
cp -R "$SRC_REPO/install.sh" "$SRC_REPO/bin" "$SRC_REPO/templates" "$SRC_REPO/integrations" "$REPO/"
chmod +x "$REPO/install.sh" "$REPO/bin/"*

# Seed a fake cloud root, dotfiles profile, Obsidian.app, and pre-existing agent-skills & custom configs
CLOUD_ROOT="$FAKE_HOME/My Drive"
VAULT="$CLOUD_ROOT/second-brain"
mkdir -p "$FAKE_HOME/.config/dotfiles" "$FAKE_HOME/Applications/Obsidian.app"
printf 'PROFILE="home"\nCLOUD_PROVIDER="gdrive"\nCLOUD_ROOT="%s"\n' "$CLOUD_ROOT" > "$FAKE_HOME/.config/dotfiles/profile"

# Pre-existing personal note in vault (must NEVER be overwritten by template seeding)
mkdir -p "$VAULT"
printf '# My Custom Dashboard\nDO_NOT_OVERWRITE\n' > "$VAULT/Dashboard.md"

# Pre-existing Obsidian vault (must be preserved)
OBS_JSON="$FAKE_HOME/Library/Application Support/obsidian/obsidian.json"
mkdir -p "$(dirname "$OBS_JSON")" "$FAKE_HOME/OtherVault"
printf '{"vaults":{"other":{"path":"%s","ts":1,"open":true}}}\n' "$FAKE_HOME/OtherVault" > "$OBS_JSON"

# Pre-existing agent environments & sibling tool entries (agent-skills coexistence!)
mkdir -p "$FAKE_HOME/.gemini/config/skills/deep-debug" \
         "$FAKE_HOME/.gemini/config/rules" \
         "$FAKE_HOME/.claude/skills/rex" \
         "$FAKE_HOME/Library/Application Support/Claude" \
         "$FAKE_HOME/.agents/skills/review" \
         "$FAKE_HOME/.codex"

printf '{"mcpServers":{"blender":{"command":"uvx","args":["mcp-for-blender"]}}}\n' > "$FAKE_HOME/.gemini/config/mcp_config.json"
printf '{"impeccable":{"Stop":[{"type":"command","command":"true"}]}}\n' > "$FAKE_HOME/.gemini/config/hooks.json"

# Simulate legacy symlink for ~/.claude/CLAUDE.md pointing to an existing file with agent-skills block
LEGACY_CLAUDE="$TMP/legacy-claude.md"
cat > "$LEGACY_CLAUDE" <<'EOF'
# Personal Claude Prefs

<!-- BEGIN:agent-skills -->
Agent skills rules stay intact.
<!-- END:agent-skills -->
EOF
ln -s "$LEGACY_CLAUDE" "$FAKE_HOME/.claude/CLAUDE.md"
printf '{"mcpServers":{"custom":{"command":"echo"}}}\n' > "$FAKE_HOME/.claude.json"
printf '{"mcpServers":{"desktop-tool":{"command":"echo"}}}\n' > "$FAKE_HOME/Library/Application Support/Claude/claude_desktop_config.json"
cat > "$FAKE_HOME/.codex/AGENTS.md" <<'EOF'
<!-- BEGIN:agent-skills -->
Codex agent-skills block.
<!-- END:agent-skills -->
EOF

# Create a sibling repo in ~/Developer so --scan-developer indexes it
mkdir -p "$FAKE_HOME/Developer/sample-app"
printf '# Sample App\n\nDemo project for indexing.\n' > "$FAKE_HOME/Developer/sample-app/README.md"

echo "=== Test 1: Non-interactive install using dotfiles profile ==="
out="$(
  HOME="$FAKE_HOME" \
  XDG_CONFIG_HOME="$FAKE_HOME/.config" \
  XDG_STATE_HOME="$FAKE_HOME/.local/state" \
  DEVELOPER_DIR="$FAKE_HOME/Developer" \
  SYSTEM_APPS_DIR="$FAKE_HOME/Applications" \
  SECOND_BRAIN_HOME_ONLY_DETECT=1 \
  bash "$REPO/install.sh" --non-interactive --skip-brew --plain
)"

assert_symlink_to "$REPO/vault" "$VAULT" "repo vault symlink points to cloud vault"
assert_contains "$FAKE_HOME/.config/second-brain/config" "VAULT_DIR=\"$VAULT\"" "config writes VAULT_DIR"
assert_contains "$VAULT/Dashboard.md" "DO_NOT_OVERWRITE" "existing Dashboard.md not overwritten"
assert_exists "$VAULT/AGENTS.md" "missing AGENTS.md seeded from templates"
assert_exists "$VAULT/02-Areas/three-repo-workflow.md" "missing 02-Areas/three-repo-workflow.md seeded from templates"
assert_exists "$VAULT/Second Brain.base" "missing Second Brain.base seeded"
assert_exists "$VAULT/01-Projects/sample-app/overview.md" "scan-developer indexed sample-app"
assert_symlink_to "$FAKE_HOME/.local/bin/second-brain-sync" "$REPO/bin/second-brain-sync.py" "second-brain-sync linked"

# Obsidian registration preserved existing vault + added second-brain
python3 -B - "$OBS_JSON" "$FAKE_HOME/OtherVault" "$VAULT" <<'PY'
import json, os, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
paths = {os.path.realpath(v["path"]) for v in data["vaults"].values()}
assert os.path.realpath(sys.argv[2]) in paths, "OtherVault lost"
assert os.path.realpath(sys.argv[3]) in paths, "Second Brain vault not registered"
PY
pass "obsidian.json preserves OtherVault and registers Second Brain vault"

# Antigravity / Gemini checks + coexistence
assert_symlink_to "$FAKE_HOME/.gemini/config/skills/adr" "$REPO/integrations/skills/adr" "gemini adr skill linked"
assert_symlink_to "$FAKE_HOME/.gemini/config/skills/wrap" "$REPO/integrations/skills/wrap" "gemini wrap skill linked"
assert_exists "$FAKE_HOME/.gemini/config/skills/deep-debug" "gemini sibling skill deep-debug untouched"
assert_symlink_to "$FAKE_HOME/.gemini/config/rules/second-brain.md" "$REPO/integrations/rules/second-brain.md" "gemini rule linked"
assert_contains "$FAKE_HOME/.gemini/config/mcp_config.json" '"blender"' "gemini blender MCP preserved"
assert_contains "$FAKE_HOME/.gemini/config/mcp_config.json" '"second-brain"' "gemini second-brain MCP added"
assert_contains "$FAKE_HOME/.gemini/config/hooks.json" '"impeccable"' "gemini impeccable hook preserved"
assert_contains "$FAKE_HOME/.gemini/config/hooks.json" '"second-brain-auto"' "gemini second-brain-auto hook added"

# Claude Code checks + legacy symlink conversion + coexistence
assert_symlink_to "$FAKE_HOME/.claude/skills/adr" "$REPO/integrations/skills/adr" "claude adr skill linked"
assert_symlink_to "$FAKE_HOME/.claude/skills/wrap" "$REPO/integrations/skills/wrap" "claude wrap skill linked"
assert_exists "$FAKE_HOME/.claude/skills/rex" "claude sibling skill rex untouched"
if [ ! -L "$FAKE_HOME/.claude/CLAUDE.md" ] && [ -f "$FAKE_HOME/.claude/CLAUDE.md" ]; then
  pass "legacy ~/.claude/CLAUDE.md symlink converted to real file"
else
  fail "legacy ~/.claude/CLAUDE.md was not converted to real file"
fi
assert_not_contains "$LEGACY_CLAUDE" "BEGIN:second-brain" "legacy target file untouched"
assert_contains "$FAKE_HOME/.claude/CLAUDE.md" "BEGIN:agent-skills" "claude agent-skills block preserved"
assert_contains "$FAKE_HOME/.claude/CLAUDE.md" "BEGIN:second-brain" "claude second-brain block added"
assert_contains "$FAKE_HOME/.claude.json" '"custom"' "claude custom MCP preserved"
assert_contains "$FAKE_HOME/.claude.json" '"second-brain"' "claude second-brain MCP added"

# Claude Desktop checks
assert_contains "$FAKE_HOME/Library/Application Support/Claude/claude_desktop_config.json" '"desktop-tool"' "claude desktop existing MCP preserved"
assert_contains "$FAKE_HOME/Library/Application Support/Claude/claude_desktop_config.json" '"second-brain"' "claude desktop second-brain MCP added"

# Codex checks
assert_symlink_to "$FAKE_HOME/.agents/skills/adr" "$REPO/integrations/skills/adr" "codex adr skill linked"
assert_symlink_to "$FAKE_HOME/.agents/skills/wrap" "$REPO/integrations/skills/wrap" "codex wrap skill linked"
assert_exists "$FAKE_HOME/.agents/skills/review" "codex sibling skill review untouched"
assert_contains "$FAKE_HOME/.codex/AGENTS.md" "BEGIN:agent-skills" "codex agent-skills block preserved"
assert_contains "$FAKE_HOME/.codex/AGENTS.md" "BEGIN:second-brain" "codex second-brain block added"

# Dotfiles bonding hooks
assert_symlink_to "$FAKE_HOME/.config/dotfiles/theme.d/obsidian-theme" "$REPO/bin/obsidian-theme.py" "theme.d hook linked"
assert_symlink_to "$FAKE_HOME/.config/dotfiles/doctor.d/second-brain" "$REPO/bin/second-brain-doctor" "doctor.d hook linked"

# Manual steps box in plain output
if grep -q "Manual Steps Remaining" <<<"$out"; then
  pass "plain output prints highlighted Manual Steps Remaining box"
else
  fail "plain output missing Manual Steps Remaining box"
fi

echo "=== Test 2: second-brain-doctor passes cleanly ==="
doc_rc=0
HOME="$FAKE_HOME" \
  XDG_CONFIG_HOME="$FAKE_HOME/.config" \
  SYSTEM_APPS_DIR="$FAKE_HOME/Applications" \
  "$FAKE_HOME/.config/dotfiles/doctor.d/second-brain" >/dev/null 2>&1 || doc_rc=$?
assert_eq "$doc_rc" "0" "doctor.d/second-brain exits 0"

echo "=== Test 3: --uninstall removes ONLY second-brain entries and preserves vault & siblings ==="
HOME="$FAKE_HOME" \
  XDG_CONFIG_HOME="$FAKE_HOME/.config" \
  XDG_STATE_HOME="$FAKE_HOME/.local/state" \
  bash "$REPO/install.sh" --uninstall >/dev/null

assert_not_exists "$REPO/vault" "repo vault symlink removed"
assert_exists "$VAULT/Dashboard.md" "actual vault Dashboard.md preserved on uninstall"
assert_contains "$VAULT/Dashboard.md" "DO_NOT_OVERWRITE" "vault data untouched on uninstall"
assert_not_exists "$FAKE_HOME/.gemini/config/skills/adr" "gemini adr removed"
assert_exists "$FAKE_HOME/.gemini/config/skills/deep-debug" "gemini sibling skill preserved on uninstall"
assert_contains "$FAKE_HOME/.gemini/config/mcp_config.json" '"blender"' "gemini blender MCP preserved on uninstall"
assert_not_contains "$FAKE_HOME/.gemini/config/mcp_config.json" '"second-brain"' "gemini second-brain MCP removed"
assert_contains "$FAKE_HOME/.gemini/config/hooks.json" '"impeccable"' "gemini impeccable hook preserved on uninstall"
assert_not_contains "$FAKE_HOME/.gemini/config/hooks.json" '"second-brain-auto"' "gemini second-brain-auto hook removed"
assert_not_exists "$FAKE_HOME/.claude/skills/wrap" "claude wrap removed"
assert_exists "$FAKE_HOME/.claude/skills/rex" "claude rex preserved on uninstall"
assert_contains "$FAKE_HOME/.claude/CLAUDE.md" "BEGIN:agent-skills" "claude agent-skills block preserved on uninstall"
assert_not_contains "$FAKE_HOME/.claude/CLAUDE.md" "BEGIN:second-brain" "claude second-brain block removed"
assert_contains "$FAKE_HOME/.claude.json" '"custom"' "claude custom MCP preserved on uninstall"
assert_not_contains "$FAKE_HOME/.claude.json" '"second-brain"' "claude second-brain MCP removed"
assert_contains "$FAKE_HOME/.codex/AGENTS.md" "BEGIN:agent-skills" "codex agent-skills block preserved on uninstall"
assert_not_contains "$FAKE_HOME/.codex/AGENTS.md" "BEGIN:second-brain" "codex second-brain block removed"
assert_not_exists "$FAKE_HOME/.config/dotfiles/theme.d/obsidian-theme" "theme.d hook removed"
assert_not_exists "$FAKE_HOME/.config/dotfiles/doctor.d/second-brain" "doctor.d hook removed"

echo "=== Test 4: Explicit --vault override without dotfiles profile ==="
FAKE_HOME2="$TMP/home2"
REPO2="$FAKE_HOME2/Developer/second-brain"
mkdir -p "$REPO2" "$FAKE_HOME2/.gemini"
cp -R "$SRC_REPO/install.sh" "$SRC_REPO/bin" "$SRC_REPO/templates" "$SRC_REPO/integrations" "$REPO2/"
chmod +x "$REPO2/install.sh" "$REPO2/bin/"*
CUSTOM_VAULT="$FAKE_HOME2/CustomCloud/sb"
HOME="$FAKE_HOME2" \
  XDG_CONFIG_HOME="$FAKE_HOME2/.config" \
  XDG_STATE_HOME="$FAKE_HOME2/.local/state" \
  DEVELOPER_DIR="$FAKE_HOME2/Developer" \
  SECOND_BRAIN_HOME_ONLY_DETECT=1 \
  bash "$REPO2/install.sh" --vault "$CUSTOM_VAULT" --non-interactive --skip-brew --plain >/dev/null

assert_symlink_to "$REPO2/vault" "$CUSTOM_VAULT" "--vault override links custom vault"
assert_exists "$CUSTOM_VAULT/Dashboard.md" "--vault seeds Dashboard.md into new folder"
assert_contains "$FAKE_HOME2/.config/second-brain/config" "VAULT_DIR=\"$CUSTOM_VAULT\"" "--vault saved in config"

echo "=== Test 5: Zen TUI --worker FD protocol compatibility ==="
python3 -B - "$REPO2" "$FAKE_HOME2" "$CUSTOM_VAULT" <<'PY'
import importlib.util, json, os, subprocess, sys
from pathlib import Path

repo = Path(sys.argv[1])
fake_home = Path(sys.argv[2])
vault = Path(sys.argv[3])

spec = importlib.util.spec_from_file_location("install_tui", str(repo / "bin" / "install-tui.py"))
assert spec is not None and spec.loader is not None
tui = importlib.util.module_from_spec(spec)
sys.modules["install_tui"] = tui
spec.loader.exec_module(tui)

ev_r, ev_w = os.pipe()
rep_r, rep_w = os.pipe()
env = dict(
    os.environ,
    HOME=str(fake_home),
    XDG_CONFIG_HOME=str(fake_home / ".config"),
    XDG_STATE_HOME=str(fake_home / ".local" / "state"),
    DEVELOPER_DIR=str(fake_home / "Developer"),
    SECOND_BRAIN_HOME_ONLY_DETECT="1",
    TUI_EVENT_FD=str(ev_w),
    TUI_REPLY_FD=str(rep_r),
)
proc = subprocess.Popen(
    ["bash", str(repo / "install.sh"), "--worker", "--vault", str(vault), "--non-interactive", "--skip-brew"],
    env=env,
    pass_fds=(ev_w, rep_r),
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    text=True,
)
os.close(ev_w)
os.close(rep_r)

state = tui.AppState(title="Second Brain")
events = []
with os.fdopen(ev_r, "r", encoding="utf-8") as reader:
    for line in reader:
        line = line.strip()
        if not line:
            continue
        ev = json.loads(line)
        events.append(ev)
        state.handle_event(ev)

os.close(rep_w)
out, err = proc.communicate(timeout=15)
assert proc.returncode == 0, f"worker failed rc={proc.returncode}: {err}"
types = [e["type"] for e in events]
assert types[0] == "init", f"first event not init: {types}"
assert types.count("step") == 4, f"expected 4 steps, got {types.count('step')}"
assert types.count("manual_action") >= 2, f"expected >=2 manual_action events, got {types}"
assert types[-1] == "done", f"last event not done: {types}"
assert state.finished, "InstallerState did not mark finished"
assert len(state.manual_actions) >= 2, f"manual_actions not collected: {state.manual_actions}"
PY
pass "install.sh --worker emits valid TUI protocol events consumed by bin/install-tui.py"

if [ "$FAILS" -eq 0 ]; then
  echo "ALL INSTALL TESTS PASSED"
else
  echo "$FAILS failure(s)" >&2
  exit 1
fi
