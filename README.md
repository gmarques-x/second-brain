# Second Brain

**Code-only** Obsidian & cross-agent knowledge workflow for macOS. Zero personal notes live in this repository — your actual Markdown vault stays in your cloud-mirrored folder (Google Drive Mirror on Home Macs, OneDrive on Pro Macs) and is linked locally at `~/Developer/second-brain/vault` (gitignored).

## Architecture

```mermaid
flowchart LR
  Agents["Local AI Agents (Antigravity · Claude Code/Desktop · Codex)"] <-->|"MCP + /adr + /wrap + hooks"| Vault["~/Developer/second-brain/vault -> <Cloud>/second-brain"]
  Obsidian["Obsidian"] <--> Vault
  Vault <-->|"Google Drive Mirror / OneDrive"| Cloud["Web & Mobile AI"]
  Dotfiles["dotfiles (optional)"] -.->|"profile · theme.d · doctor.d"| SB["second-brain"]
```

- **Local speed, cloud reach:** Local agents and Obsidian read/write native APFS files directly with zero lag, while Google Drive Mirror or OneDrive keeps the vault continuously synced for web and mobile AI tools.
- **Standalone & auto-bonding (4-repo ecosystem):** Works with or without sibling repos (`dotfiles`, `agent-skills`, `lab-vpn`). Reads `~/.config/dotfiles/profile` (`PROFILE`, `CLOUD_PROVIDER`, `CLOUD_ROOT`) if present, drops hooks into `~/.config/dotfiles/theme.d/obsidian-theme` and `~/.config/dotfiles/doctor.d/second-brain`, and seeds `AGENTS.md` + `02-Areas/four-repo-workflow.md` so local and cloud AI agents understand how all 4 repos work together.
- **Non-destructive multi-agent wiring:** Uses per-skill symlinks (`adr`, `wrap`), atomic JSON merges (`second-brain` MCP server & `second-brain-auto` hook), and `<!-- BEGIN:second-brain -->` marked blocks so sibling toolkits like `agent-skills` and existing MCP servers are never clobbered.

### 4-Repo Ecosystem

| Repo | Role | Bonding Seams |
| --- | --- | --- |
| **`dotfiles`** | Pure macOS OS, shell, apps, 24-theme switcher, Home (Google Drive Mirror) vs Pro (OneDrive + single Work GitHub) profile | Writes `~/.config/dotfiles/profile`; runs `theme.d/*` & `doctor.d/*` |
| **`second-brain`** | Code-only Obsidian + cross-agent MCP/skills/hooks/templates (zero personal data in Git) | Reads `profile`; drops `theme.d/obsidian-theme` & `doctor.d/second-brain` |
| **`agent-skills`** | Portable public skills, subagents, global rules, and hooks for Gemini/Claude/Codex | Drops `doctor.d/agent-skills`; coexists via per-skill symlinks & marked blocks |
| **`lab-vpn`** | Standalone macOS WireGuard menu bar app + root helper (encrypted backups in `<Cloud>/lab-vpn`) | Reads `profile`; drops `doctor.d/lab-vpn` |

## Quick Start

```bash
git clone https://github.com/gmarques-x/second-brain.git ~/Developer/second-brain
cd ~/Developer/second-brain
./install.sh
```

### Installer Options

```bash
./install.sh                              # Interactive Zen TUI
./install.sh --vault ~/My\ Drive/second-brain --non-interactive
./install.sh --uninstall                  # Removes symlinks, hooks, MCP & blocks (never deletes vault notes)
```

## What `install.sh` Sets Up

1. **Vault & Templates:** Detects `CLOUD_ROOT` from `~/.config/dotfiles/profile` (or prompts), seeds missing PARA folders and generic templates without overwriting existing notes, creates gitignored `vault -> <VAULT_DIR>`, and writes `~/.config/second-brain/config`.
2. **Obsidian:** Installs Obsidian via Homebrew if missing and registers your vault in `obsidian.json` while preserving other vaults.
3. **Installed AI Agents (auto-detected):**
   - **Antigravity / `agy` (`~/.gemini/config/`):** `skills/{adr,wrap}`, `rules/second-brain.md`, `second-brain` MCP server, `second-brain-auto` lifecycle hooks.
   - **Claude Code (`~/.claude/`):** `skills/{adr,wrap}`, `<!-- BEGIN:second-brain -->` block in `CLAUDE.md`, `second-brain` MCP server in `~/.claude.json`.
   - **Claude Desktop:** `second-brain` MCP server in `claude_desktop_config.json`.
   - **Codex (`~/.agents/skills/`, `~/.codex/AGENTS.md`):** `skills/{adr,wrap}` and `<!-- BEGIN:second-brain -->` block.
4. **Dotfiles Bonding:** Registers `theme.d/obsidian-theme` (live Obsidian theme & graph colors on `theme <name>`) and `doctor.d/second-brain` (checked by `dots-doctor`).

## Testing

```bash
for t in tests/*.test.py; do python3 -B "$t" -v || exit 1; done
bash tests/install.test.sh
```
