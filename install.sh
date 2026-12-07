#!/usr/bin/env bash
# Standalone installer for Second Brain (code-only Obsidian & AI knowledge workflow).
# Usage:
#   ./install.sh                              Interactive Zen TUI (or plain CLI if non-TTY)
#   ./install.sh --vault <path>               Use explicit vault path
#   ./install.sh --non-interactive            Run without prompts
#   ./install.sh --plain                      Force plain CLI output
#   ./install.sh --uninstall                  Remove symlinks, hooks, MCP & blocks (keeps vault notes)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
SB_CFG_DIR="$CONFIG/second-brain"
SB_CFG="$SB_CFG_DIR/config"
DOT_PROFILE="$CONFIG/dotfiles/profile"
MERGE="$REPO/bin/config-merge.py"
SYNC_PY="$REPO/bin/second-brain-sync.py"
SYSTEM_APPS_DIR="${SYSTEM_APPS_DIR:-/Applications}"

usage() {
  cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Code-only installer for Second Brain (Obsidian vault link, templates, cross-agent
MCP/skills/hooks/rules, and dotfiles theme.d/doctor.d hooks).

Options:
  --vault <path>       Explicit path to the cloud-synced Second Brain vault
  --non-interactive    Run without prompts (auto-detects dotfiles profile or default)
  --plain              Force plain CLI output (skip Zen TUI)
  --skip-brew          Skip Homebrew Obsidian cask installation check
  --uninstall          Remove Second Brain wiring without touching vault notes
  --worker             Internal mode invoked by bin/install-tui.py
  -h, --help           Show this help
EOF
}

PLAIN_FLAG=0
WORKER_FLAG=0
NON_INTERACTIVE="${SECOND_BRAIN_NONINTERACTIVE:-0}"
SKIP_BREW="${SECOND_BRAIN_SKIP_BREW:-0}"
UNINSTALL_FLAG=0
VAULT_ARG=""
PASS_ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --plain) PLAIN_FLAG=1 ;;
    --worker) WORKER_FLAG=1 ;;
    --non-interactive) NON_INTERACTIVE=1; PASS_ARGS+=("$1") ;;
    --skip-brew) SKIP_BREW=1; PASS_ARGS+=("$1") ;;
    --uninstall) UNINSTALL_FLAG=1; PASS_ARGS+=("$1") ;;
    --vault)
      [ $# -ge 2 ] || { echo "Error: --vault requires a path argument" >&2; exit 2; }
      VAULT_ARG="$2"
      PASS_ARGS+=("--vault" "$2")
      shift
      ;;
    --vault=*)
      VAULT_ARG="${1#--vault=}"
      PASS_ARGS+=("$1")
      ;;
    *) echo "Unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

# Auto-launch Zen TUI for interactive terminal sessions unless disabled.
if [ "$WORKER_FLAG" = 0 ] && [ "$PLAIN_FLAG" = 0 ] && [ "$NON_INTERACTIVE" = 0 ] && \
   [ "$UNINSTALL_FLAG" = 0 ] && [ -z "${SECOND_BRAIN_PLAIN:-}" ] && \
   [ -t 1 ] && (: </dev/tty) 2>/dev/null && \
   command -v python3 >/dev/null 2>&1 && [ -f "$REPO/bin/install-tui.py" ]; then
  if [ "${#PASS_ARGS[@]}" -gt 0 ]; then
    exec python3 -B "$REPO/bin/install-tui.py" \
      --title "Second Brain" \
      --subtitle "Code-only Obsidian & AI knowledge installer" \
      --log-name "second-brain" \
      --worker "$REPO/install.sh" \
      "${PASS_ARGS[@]}"
  else
    exec python3 -B "$REPO/bin/install-tui.py" \
      --title "Second Brain" \
      --subtitle "Code-only Obsidian & AI knowledge installer" \
      --log-name "second-brain" \
      --worker "$REPO/install.sh"
  fi
fi

# ---------------------------------------------------------------- Colors & logging

if [ -t 1 ]; then
  B=$'\033[1m' DIM=$'\033[2m' G=$'\033[32m' Y=$'\033[33m' C=$'\033[36m' R=$'\033[31m' N=$'\033[0m'
else
  B="" DIM="" G="" Y="" C="" R="" N=""
fi

pretty() { printf '%s' "${1/#"$HOME"/\~}"; }
info()   { printf '  %s·%s %s\n' "$DIM" "$N" "$1"; }
ok()     { printf '  %s✓%s %s\n' "$G" "$N" "$1"; }
warn()   { printf '  %s!%s %s\n' "$Y" "$N" "$1" >&2; }
err()    { printf '  %s✗%s %s\n' "$R" "$N" "$1" >&2; }

# ---------------------------------------------------------------- TUI protocol

TUI_MODE=0
EVENT_FD="${TUI_EVENT_FD:-${DOTFILES_EVENT_FD:-}}"
REPLY_FD="${TUI_REPLY_FD:-${DOTFILES_REPLY_FD:-}}"
if [ "$WORKER_FLAG" = 1 ] && [ -n "$EVENT_FD" ] && [ -n "$REPLY_FD" ]; then
  case "$EVENT_FD:$REPLY_FD" in
    *[!0-9:]*) ;;
    *) TUI_MODE=1 ;;
  esac
fi

MANUAL_TITLES=()
MANUAL_STEPS=()
MANUAL_VERIFY=()
STEP_WARN=0

json_esc() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\t'/\\t}"
  s="${s//$'\r'/\\r}"
  s="${s//$'\n'/\\n}"
  printf '%s' "$s"
}

emit() {
  [ "$TUI_MODE" = 1 ] || return 0
  eval "printf '%s\n' \"\$1\" >&$EVENT_FD"
}

tui_reply() {
  local line=""
  eval "IFS= read -r line <&$REPLY_FD" || return 1
  printf '%s' "$line"
}

tui_step_start() {
  local idx="$1" title="$2"
  if [ "$TUI_MODE" = 1 ]; then
    emit "{\"type\":\"step\",\"index\":$idx,\"title\":\"$(json_esc "$title")\"}"
  else
    printf '\n%s%d. %s%s\n' "$B$C" "$((idx + 1))" "$title" "$N"
  fi
}

tui_task_start() {
  if [ "$TUI_MODE" = 1 ]; then
    emit "{\"type\":\"task_start\",\"name\":\"$(json_esc "$1")\"}"
  else
    info "$1"
  fi
}

tui_task_done() {
  local name="$1" note="${2:-}"
  if [ "$TUI_MODE" = 1 ]; then
    emit "{\"type\":\"task_done\",\"name\":\"$(json_esc "$name")\",\"note\":\"$(json_esc "$note")\"}"
  else
    ok "${note:+$name ($note)}${note:-$name}"
  fi
}

tui_task_warn() {
  local name="$1" note="${2:-}"
  STEP_WARN=1
  if [ "$TUI_MODE" = 1 ]; then
    emit "{\"type\":\"task_warn\",\"name\":\"$(json_esc "$name")\",\"note\":\"$(json_esc "$note")\"}"
  else
    warn "${note:+$name: $note}${note:-$name}"
  fi
}

tui_task_skip() {
  local name="$1"
  if [ "$TUI_MODE" = 1 ]; then
    emit "{\"type\":\"task_skip\",\"name\":\"$(json_esc "$name")\"}"
  else
    info "skipped: $name"
  fi
}

add_manual_action() {
  local title="$1" step_text="$2" verify="${3:-second-brain-doctor}"
  MANUAL_TITLES+=("$title")
  MANUAL_STEPS+=("$step_text")
  MANUAL_VERIFY+=("$verify")
  if [ "$TUI_MODE" = 1 ]; then
    emit "{\"type\":\"manual_action\",\"title\":\"$(json_esc "$title")\",\"steps\":[\"$(json_esc "$step_text")\"],\"verify\":\"$(json_esc "$verify")\"}"
  fi
}

print_plain_manual_summary() {
  [ "$TUI_MODE" = 0 ] || return 0
  [ "${#MANUAL_TITLES[@]}" -gt 0 ] || return 0
  printf '\n%s%s┌─ Manual Steps Remaining ─────────────────────────────────────────%s\n' "$B" "$Y" "$N"
  local i
  for i in "${!MANUAL_TITLES[@]}"; do
    printf '%s%s│%s %s%s%s\n' "$B" "$Y" "$N" "$B" "${MANUAL_TITLES[$i]}" "$N"
    printf '%s%s│%s   → %s\n' "$B" "$Y" "$N" "${MANUAL_STEPS[$i]}"
    if [ -n "${MANUAL_VERIFY[$i]}" ]; then
      printf '%s%s│%s   %sVerify: %s%s\n' "$B" "$Y" "$N" "$DIM" "${MANUAL_VERIFY[$i]}" "$N"
    fi
  done
  printf '%s%s└──────────────────────────────────────────────────────────────────%s\n' "$B" "$Y" "$N"
}

# ---------------------------------------------------------------- Helpers

expand_path() {
  local raw="$1"
  raw="${raw//\$HOME/$HOME}"
  raw="${raw//\$\{HOME\}/$HOME}"
  case "$raw" in
    "~") printf '%s' "$HOME" ;;
    "~/"*) printf '%s/%s' "$HOME" "${raw#\~/}" ;;
    *) printf '%s' "$raw" ;;
  esac
}

read_kv() {
  local file="$1" key="$2"
  [ -f "$file" ] || return 1
  python3 -B - "$file" "$key" "$HOME" <<'PY' 2>/dev/null
import sys
path, want, home = sys.argv[1], sys.argv[2], sys.argv[3]
for raw in open(path, encoding="utf-8"):
    s = raw.strip()
    if not s or s.startswith("#") or "=" not in s:
        continue
    k, v = s.split("=", 1)
    if k.strip() == want:
        v = v.strip()
        if len(v) >= 2 and v[0] == v[-1] and v[0] in ('"', "'"):
            v = v[1:-1]
        v = v.replace("$HOME", home).replace("${HOME}", home)
        if v.startswith("~/"):
            v = home + v[1:]
        print(v)
        sys.exit(0)
sys.exit(1)
PY
}

ensure_real_dir() {
  local dir="$1"
  if [ -L "$dir" ]; then
    # Safely replace legacy whole-directory symlinks (e.g. old second-brain/agents/skills)
    local target
    target="$(readlink "$dir" 2>/dev/null || true)"
    if [ ! -d "$dir" ] || [[ "$target" == *second-brain* ]]; then
      rm -f "$dir"
    fi
  fi
  mkdir -p "$dir"
}

link_item() {
  local src="$1" dest="$2"
  ensure_real_dir "$(dirname "$dest")"
  if [ -L "$dest" ] && [ "$dest" -ef "$src" ]; then
    return 0
  fi
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    mv "$dest" "$dest.bak.$(date +%Y%m%d%H%M%S)"
  fi
  ln -sfn "$src" "$dest"
}

unlink_if_owned() {
  local dest="$1" expected_prefix="$2"
  [ -L "$dest" ] || return 0
  local target resolved_prefix
  target="$(readlink "$dest" 2>/dev/null || true)"
  resolved_prefix="$(cd "$expected_prefix" 2>/dev/null && pwd -P || printf '%s' "$expected_prefix")"
  if [[ "$target" == "$expected_prefix"* ]] || [[ "$target" == "$resolved_prefix"* ]]; then
    rm -f "$dest"
    return 0
  fi
  return 1
}

seed_file_if_missing() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  if [ ! -e "$dest" ]; then
    cp "$src" "$dest"
    return 0
  fi
  return 1
}

detect_onedrive_root() {
  local d
  for d in "$HOME/Library/CloudStorage"/OneDrive*; do
    if [ -d "$d" ]; then
      printf '%s' "$d"
      return 0
    fi
  done
  printf '%s' "$HOME/Library/CloudStorage/OneDrive-Personal"
}

detect_agent_gemini() {
  [ -d "$HOME/.gemini" ] && return 0
  [ "${SECOND_BRAIN_HOME_ONLY_DETECT:-0}" = 1 ] && return 1
  command -v agy >/dev/null 2>&1
}

detect_agent_claude_code() {
  [ -d "$HOME/.claude" ] || [ -f "$HOME/.claude.json" ] && return 0
  [ "${SECOND_BRAIN_HOME_ONLY_DETECT:-0}" = 1 ] && return 1
  command -v claude >/dev/null 2>&1
}

detect_agent_claude_desktop() {
  [ -d "$HOME/Library/Application Support/Claude" ] && return 0
  [ "${SECOND_BRAIN_HOME_ONLY_DETECT:-0}" = 1 ] && return 1
  [ -d "$SYSTEM_APPS_DIR/Claude.app" ] || [ -d "$HOME/Applications/Claude.app" ]
}

detect_agent_codex() {
  [ -d "$HOME/.codex" ] || [ -d "$HOME/.agents" ] && return 0
  [ "${SECOND_BRAIN_HOME_ONLY_DETECT:-0}" = 1 ] && return 1
  command -v codex >/dev/null 2>&1
}

# ---------------------------------------------------------------- Uninstall

run_uninstall() {
  printf '%sUninstalling Second Brain wiring%s (vault notes are NEVER deleted)\n' "$B" "$N"

  # 1. Local vault symlink & sync binary
  if [ -L "$REPO/vault" ]; then
    rm -f "$REPO/vault"
    ok "removed $(pretty "$REPO/vault") symlink"
  fi
  unlink_if_owned "$HOME/.local/bin/second-brain-sync" "$REPO" && ok "removed ~/.local/bin/second-brain-sync" || true

  # 2. Antigravity / Gemini
  unlink_if_owned "$HOME/.gemini/config/skills/adr" "$REPO" && ok "removed ~/.gemini/config/skills/adr" || true
  unlink_if_owned "$HOME/.gemini/config/skills/wrap" "$REPO" && ok "removed ~/.gemini/config/skills/wrap" || true
  unlink_if_owned "$HOME/.gemini/config/rules/second-brain.md" "$REPO" && ok "removed ~/.gemini/config/rules/second-brain.md" || true
  if [ -f "$HOME/.gemini/config/mcp_config.json" ]; then
    python3 -B "$MERGE" json-remove --file "$HOME/.gemini/config/mcp_config.json" --path mcpServers --key second-brain
    ok "removed 'second-brain' MCP from ~/.gemini/config/mcp_config.json"
  fi
  if [ -f "$HOME/.gemini/config/hooks.json" ]; then
    python3 -B "$MERGE" json-remove --file "$HOME/.gemini/config/hooks.json" --key second-brain-auto
    ok "removed 'second-brain-auto' hook from ~/.gemini/config/hooks.json"
  fi

  # 3. Claude Code
  unlink_if_owned "$HOME/.claude/skills/adr" "$REPO" && ok "removed ~/.claude/skills/adr" || true
  unlink_if_owned "$HOME/.claude/skills/wrap" "$REPO" && ok "removed ~/.claude/skills/wrap" || true
  if [ -f "$HOME/.claude/CLAUDE.md" ]; then
    python3 -B "$MERGE" block-remove --file "$HOME/.claude/CLAUDE.md" --id second-brain
    ok "removed second-brain block from ~/.claude/CLAUDE.md"
  fi
  if [ -f "$HOME/.claude.json" ]; then
    python3 -B "$MERGE" json-remove --file "$HOME/.claude.json" --path mcpServers --key second-brain
    ok "removed 'second-brain' MCP from ~/.claude.json"
  fi

  # 4. Claude Desktop
  local cd_cfg="$HOME/Library/Application Support/Claude/claude_desktop_config.json"
  if [ -f "$cd_cfg" ]; then
    python3 -B "$MERGE" json-remove --file "$cd_cfg" --path mcpServers --key second-brain
    ok "removed 'second-brain' MCP from claude_desktop_config.json"
  fi

  # 5. Codex
  unlink_if_owned "$HOME/.agents/skills/adr" "$REPO" && ok "removed ~/.agents/skills/adr" || true
  unlink_if_owned "$HOME/.agents/skills/wrap" "$REPO" && ok "removed ~/.agents/skills/wrap" || true
  if [ -f "$HOME/.codex/AGENTS.md" ]; then
    python3 -B "$MERGE" block-remove --file "$HOME/.codex/AGENTS.md" --id second-brain
    ok "removed second-brain block from ~/.codex/AGENTS.md"
  fi

  # 6. Dotfiles hooks & config
  unlink_if_owned "$CONFIG/dotfiles/theme.d/obsidian-theme" "$REPO" && ok "removed theme.d/obsidian-theme" || true
  unlink_if_owned "$CONFIG/dotfiles/doctor.d/second-brain" "$REPO" && ok "removed doctor.d/second-brain" || true
  if [ -f "$SB_CFG" ]; then
    rm -f "$SB_CFG"
    rmdir "$SB_CFG_DIR" 2>/dev/null || true
    ok "removed $(pretty "$SB_CFG")"
  fi

  printf '\n%sUninstall complete.%s Your cloud vault notes remain untouched.\n' "$G$B" "$N"
}

if [ "$UNINSTALL_FLAG" = 1 ]; then
  run_uninstall
  exit 0
fi

# ---------------------------------------------------------------- Install Flow

if [ "$TUI_MODE" = 1 ]; then
  emit '{"type":"init","title":"Second Brain","subtitle":"Code-only Obsidian & AI knowledge installer","steps":["Vault & Templates","Obsidian","Cross-Agent Wiring","Dotfiles Bonding"]}'
else
  printf '%sSecond Brain Installer%s  %s\n' "$B" "$N" "$(pretty "$REPO")"
fi

# ---- Step 0: Vault & Templates
STEP_WARN=0
tui_step_start 0 "Vault & Templates"

CLOUD_PROVIDER=""
CLOUD_ROOT=""
if [ -f "$DOT_PROFILE" ]; then
  CLOUD_PROVIDER="$(read_kv "$DOT_PROFILE" CLOUD_PROVIDER || true)"
  CLOUD_ROOT="$(read_kv "$DOT_PROFILE" CLOUD_ROOT || true)"
fi

VAULT_DIR=""
if [ -n "$VAULT_ARG" ]; then
  VAULT_DIR="$(expand_path "$VAULT_ARG")"
elif [ -n "$CLOUD_ROOT" ]; then
  VAULT_DIR="${CLOUD_ROOT%/}/second-brain"
elif [ "$NON_INTERACTIVE" = 1 ]; then
  EXISTING_VAULT="$(read_kv "$SB_CFG" VAULT_DIR || true)"
  if [ -n "$EXISTING_VAULT" ]; then
    VAULT_DIR="$EXISTING_VAULT"
  else
    VAULT_DIR="$HOME/My Drive/second-brain"
    CLOUD_PROVIDER="${CLOUD_PROVIDER:-gdrive}"
  fi
else
  GDRIVE_OPT="$HOME/My Drive/second-brain"
  ONEDRIVE_OPT="$(detect_onedrive_root)/second-brain"
  if [ "$TUI_MODE" = 1 ]; then
    emit "{\"type\":\"request_select\",\"id\":\"vault-location\",\"title\":\"Choose Second Brain Vault Location\",\"subtitle\":\"Stored in cloud storage for web/mobile AI, linked locally for SSD speed\",\"options\":[{\"value\":\"gdrive\",\"label\":\"Google Drive Mirror\",\"description\":\"$(json_esc "$(pretty "$GDRIVE_OPT")")\"},{\"value\":\"onedrive\",\"label\":\"OneDrive\",\"description\":\"$(json_esc "$(pretty "$ONEDRIVE_OPT")")\"},{\"value\":\"custom\",\"label\":\"Custom folder path\",\"description\":\"Enter any local or cloud-mirrored directory\"}],\"default\":0}"
    sel_resp="$(tui_reply || printf '{}')"
    sel_id="$(python3 -B -c 'import json,sys; d=json.loads(sys.stdin.read() or "{}"); print(d.get("value", "gdrive"))' <<<"$sel_resp" 2>/dev/null || printf 'gdrive')"
    case "$sel_id" in
      onedrive) VAULT_DIR="$ONEDRIVE_OPT"; CLOUD_PROVIDER="onedrive" ;;
      custom)
        emit '{"type":"request_prompt","id":"vault-custom","title":"Custom Vault Path","subtitle":"Enter absolute path or ~/... path for your Second Brain vault","fields":[{"key":"vault","label":"Vault path","default":"~/My Drive/second-brain","required":true}]}'
        prompt_resp="$(tui_reply || printf '{}')"
        custom_val="$(python3 -B -c 'import json,sys; d=json.loads(sys.stdin.read() or "{}"); vals=d.get("values") or {}; print(vals.get("vault") or d.get("value") or "")' <<<"$prompt_resp" 2>/dev/null || true)"
        VAULT_DIR="$(expand_path "${custom_val:-$GDRIVE_OPT}")"
        CLOUD_PROVIDER="custom"
        ;;
      *) VAULT_DIR="$GDRIVE_OPT"; CLOUD_PROVIDER="gdrive" ;;
    esac
  else
    printf '  Select vault location:\n'
    printf '    1) Google Drive Mirror (%s)\n' "$(pretty "$GDRIVE_OPT")"
    printf '    2) OneDrive (%s)\n' "$(pretty "$ONEDRIVE_OPT")"
    printf '    3) Custom path\n'
    printf '  Choice [1]: '
    read -r choice </dev/tty || choice="1"
    case "${choice:-1}" in
      2) VAULT_DIR="$ONEDRIVE_OPT"; CLOUD_PROVIDER="onedrive" ;;
      3)
        printf '  Enter vault path: '
        read -r custom_val </dev/tty || custom_val="$GDRIVE_OPT"
        VAULT_DIR="$(expand_path "${custom_val:-$GDRIVE_OPT}")"
        CLOUD_PROVIDER="custom"
        ;;
      *) VAULT_DIR="$GDRIVE_OPT"; CLOUD_PROVIDER="gdrive" ;;
    esac
  fi
fi

tui_task_start "Prepare vault directory"
mkdir -p "$VAULT_DIR/00-Inbox" \
         "$VAULT_DIR/01-Projects/_template" \
         "$VAULT_DIR/02-Areas" \
         "$VAULT_DIR/03-Resources/templates" \
         "$VAULT_DIR/04-Sessions"
tui_task_done "Prepare vault directory" "$(pretty "$VAULT_DIR")"

tui_task_start "Seed missing templates (non-destructive)"
seeded=0
for rel in \
  "AGENTS.md" \
  "Dashboard.md" \
  "Second Brain Map.canvas" \
  "Second Brain.base" \
  "01-Projects/_template/overview.md" \
  "01-Projects/_template/decisions.md" \
  "02-Areas/three-repo-workflow.md" \
  "03-Resources/templates/session.md" \
  "03-Resources/templates/adr.md"; do
  if [ -f "$REPO/templates/$rel" ]; then
    if seed_file_if_missing "$REPO/templates/$rel" "$VAULT_DIR/$rel"; then
      seeded=$((seeded + 1))
    fi
  fi
done
tui_task_done "Seed missing templates (non-destructive)" "$seeded new"

tui_task_start "Link repo vault symlink & write config"
if [ -e "$REPO/vault" ] && [ ! -L "$REPO/vault" ]; then
  tui_task_warn "Repo vault symlink" "$(pretty "$REPO/vault") is a real directory; skipped replacing it"
else
  ln -sfn "$VAULT_DIR" "$REPO/vault"
  mkdir -p "$SB_CFG_DIR"
  python3 -B - "$SB_CFG" "$VAULT_DIR" "${CLOUD_PROVIDER:-custom}" <<'PY'
import os, sys, tempfile
cfg_path, vault_dir, provider = sys.argv[1], sys.argv[2], sys.argv[3]
content = f'# Generated by second-brain/install.sh\nVAULT_DIR="{vault_dir}"\nCLOUD_PROVIDER="{provider}"\n'
fd, tmp = tempfile.mkstemp(prefix=".config.tmp.", dir=os.path.dirname(cfg_path))
with os.fdopen(fd, "w", encoding="utf-8") as f:
    f.write(content)
os.chmod(tmp, 0o644)
os.replace(tmp, cfg_path)
PY
  link_item "$SYNC_PY" "$HOME/.local/bin/second-brain-sync"
  tui_task_done "Link repo vault symlink & write config" "$(pretty "$SB_CFG")"
fi

# ---- Step 1: Obsidian
STEP_WARN=0
tui_step_start 1 "Obsidian"

tui_task_start "Check Obsidian installation"
if [ -d "$SYSTEM_APPS_DIR/Obsidian.app" ] || [ -d "$HOME/Applications/Obsidian.app" ]; then
  tui_task_done "Check Obsidian installation" "already installed"
elif [ "$SKIP_BREW" = 1 ]; then
  tui_task_skip "Obsidian Homebrew install (--skip-brew)"
else
  BREW_CMD="${BREW_BIN:-$(command -v brew 2>/dev/null || true)}"
  if [ -n "$BREW_CMD" ] && [ -x "$BREW_CMD" ]; then
    if "$BREW_CMD" install --cask obsidian >/dev/null 2>&1; then
      tui_task_done "Install Obsidian" "brew cask"
    else
      tui_task_warn "Install Obsidian" "brew install --cask obsidian failed"
      add_manual_action "Install Obsidian" "Run: brew install --cask obsidian" "ls /Applications/Obsidian.app"
    fi
  else
    tui_task_warn "Obsidian not found" "Homebrew unavailable"
    add_manual_action "Install Obsidian" "Install Obsidian from https://obsidian.md or via Homebrew" "ls /Applications/Obsidian.app"
  fi
fi

tui_task_start "Register vault in obsidian.json"
OBS_JSON="$HOME/Library/Application Support/obsidian/obsidian.json"
if python3 -B "$MERGE" obsidian-register --file "$OBS_JSON" --vault "$VAULT_DIR"; then
  tui_task_done "Register vault in obsidian.json" "$(pretty "$VAULT_DIR")"
else
  tui_task_warn "Register vault in obsidian.json" "failed to update obsidian.json"
fi

# ---- Step 2: AI Agents (Non-Destructive Wiring)
STEP_WARN=0
tui_step_start 2 "Cross-Agent Wiring"

NPX_BIN="$(command -v npx 2>/dev/null || printf '/opt/homebrew/bin/npx')"
MCP_SERVER_JSON="$(python3 -B - "$NPX_BIN" "$VAULT_DIR" <<'PY'
import json, os, sys
npx_bin, vault = sys.argv[1], os.path.realpath(sys.argv[2])
print(json.dumps({
    "command": npx_bin,
    "args": ["-y", "@modelcontextprotocol/server-filesystem", vault],
    "env": {"PATH": "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"},
}))
PY
)"

wired_agents=0

# 2a. Antigravity / Gemini
if detect_agent_gemini; then
  tui_task_start "Wire Antigravity / Gemini (~/.gemini/config)"
  ensure_real_dir "$HOME/.gemini/config/skills"
  ensure_real_dir "$HOME/.gemini/config/rules"
  link_item "$REPO/integrations/skills/adr" "$HOME/.gemini/config/skills/adr"
  link_item "$REPO/integrations/skills/wrap" "$HOME/.gemini/config/skills/wrap"
  link_item "$REPO/integrations/rules/second-brain.md" "$HOME/.gemini/config/rules/second-brain.md"
  python3 -B "$MERGE" json-merge \
    --file "$HOME/.gemini/config/mcp_config.json" \
    --path mcpServers --key second-brain --value-json "$MCP_SERVER_JSON"
  python3 -B "$MERGE" json-merge \
    --file "$HOME/.gemini/config/hooks.json" \
    --key second-brain-auto \
    --value-file "$REPO/integrations/hooks/second-brain.json" \
    --extract-key
  wired_agents=$((wired_agents + 1))
  tui_task_done "Wire Antigravity / Gemini (~/.gemini/config)" "skills + rule + MCP + hooks"
else
  tui_task_skip "Antigravity / Gemini (not detected)"
fi

# 2b. Claude Code
if detect_agent_claude_code; then
  tui_task_start "Wire Claude Code (~/.claude)"
  ensure_real_dir "$HOME/.claude/skills"
  link_item "$REPO/integrations/skills/adr" "$HOME/.claude/skills/adr"
  link_item "$REPO/integrations/skills/wrap" "$HOME/.claude/skills/wrap"
  python3 -B "$MERGE" block-upsert \
    --file "$HOME/.claude/CLAUDE.md" \
    --id second-brain \
    --content-file "$REPO/integrations/instructions/block.md"
  python3 -B "$MERGE" json-merge \
    --file "$HOME/.claude.json" \
    --path mcpServers --key second-brain --value-json "$MCP_SERVER_JSON"
  wired_agents=$((wired_agents + 1))
  tui_task_done "Wire Claude Code (~/.claude)" "skills + CLAUDE.md block + MCP"
else
  tui_task_skip "Claude Code (not detected)"
fi

# 2c. Claude Desktop
if detect_agent_claude_desktop; then
  tui_task_start "Wire Claude Desktop MCP"
  python3 -B "$MERGE" json-merge \
    --file "$HOME/Library/Application Support/Claude/claude_desktop_config.json" \
    --path mcpServers --key second-brain --value-json "$MCP_SERVER_JSON"
  wired_agents=$((wired_agents + 1))
  tui_task_done "Wire Claude Desktop MCP" "second-brain server"
else
  tui_task_skip "Claude Desktop (not detected)"
fi

# 2d. Codex CLI / Desktop
if detect_agent_codex; then
  tui_task_start "Wire Codex (~/.agents & ~/.codex)"
  ensure_real_dir "$HOME/.agents/skills"
  ensure_real_dir "$HOME/.codex"
  link_item "$REPO/integrations/skills/adr" "$HOME/.agents/skills/adr"
  link_item "$REPO/integrations/skills/wrap" "$HOME/.agents/skills/wrap"
  python3 -B "$MERGE" block-upsert \
    --file "$HOME/.codex/AGENTS.md" \
    --id second-brain \
    --content-file "$REPO/integrations/instructions/block.md"
  wired_agents=$((wired_agents + 1))
  tui_task_done "Wire Codex (~/.agents & ~/.codex)" "skills + AGENTS.md block"
else
  tui_task_skip "Codex (not detected)"
fi

# ---- Step 3: Dotfiles Bonding & Initial Project Scan
STEP_WARN=0
tui_step_start 3 "Dotfiles Bonding"

tui_task_start "Register theme.d & doctor.d hooks"
mkdir -p "$CONFIG/dotfiles/theme.d" "$CONFIG/dotfiles/doctor.d"
link_item "$REPO/bin/obsidian-theme.py" "$CONFIG/dotfiles/theme.d/obsidian-theme"
link_item "$REPO/bin/second-brain-doctor" "$CONFIG/dotfiles/doctor.d/second-brain"
tui_task_done "Register theme.d & doctor.d hooks" "obsidian-theme + second-brain"

if [ "${SECOND_BRAIN_SKIP_SCAN:-0}" != 1 ] && [ -d "${DEVELOPER_DIR:-$HOME/Developer}" ]; then
  tui_task_start "Index ~/Developer projects into vault"
  python3 -B "$SYNC_PY" --scan-developer >/dev/null 2>&1 || true
  tui_task_done "Index ~/Developer projects into vault" "checked"
fi

# ---- Highlighted Manual Actions
add_manual_action \
  "Open Obsidian vault once" \
  "Launch Obsidian, confirm $(pretty "$VAULT_DIR") opens cleanly, and trust community plugins if prompted." \
  "$(pretty "$REPO/bin/second-brain-doctor")"

add_manual_action \
  "Restart desktop AI agents" \
  "Restart open Antigravity, Claude Desktop, Claude Code, or Codex sessions so the 'second-brain' MCP server and /adr /wrap skills reload." \
  "$(pretty "$REPO/bin/second-brain-doctor")"

if [ "$TUI_MODE" = 1 ]; then
  emit "{\"type\":\"done\",\"next\":\"Second Brain wired ($wired_agents agent target(s), vault: $(json_esc "$(pretty "$VAULT_DIR")"))\"}"
else
  print_plain_manual_summary
  printf '\n%sDone!%s Vault: %s · Wired agent targets: %d\n' "$G$B" "$N" "$(pretty "$VAULT_DIR")" "$wired_agents"
fi
