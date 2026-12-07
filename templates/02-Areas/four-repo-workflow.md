---
title: "4-Repo Ecosystem & Agent Workflow"
type: area
status: active
created: 2026-12-07
updated: 2026-12-07
tags:
  - area
  - workflow
  - architecture
  - dotfiles
  - second-brain
  - agent-skills
  - lab-vpn
---

# 4-Repo Ecosystem & Agent Workflow

Complete operational reference for AI agents and humans working across the 4 modular macOS repositories under `~/Developer/`: **`dotfiles`**, **`second-brain`**, **`agent-skills`**, and **`lab-vpn`**.

## 1. Architecture Overview

Each repository is **100% standalone** (installable and uninstallable on its own with a shared zero-dependency Zen TUI, `bin/install-tui.py`), and **auto-bonds** with the others through lightweight local seam files under `~/.config/dotfiles/`.

```mermaid
flowchart TB
  subgraph Repos["4 Independent Public Repos (~/Developer/)"]
    D["dotfiles\nOS · Shell · Apps · 24 Themes"]
    SB["second-brain (code-only)\nObsidian · MCP · /adr · /wrap · Hooks"]
    AS["agent-skills\nSkills · Subagents · Rules · Hooks"]
    VPN["lab-vpn\nWireGuard Menu Bar App + Helper"]
  end

  subgraph Seams["Auto-Bonding Seams (~/.config/dotfiles/)"]
    P["profile\n(PROFILE · CLOUD_PROVIDER · CLOUD_ROOT)"]
    TD["theme.d/*\n(theme change hooks)"]
    DD["doctor.d/*\n(health check hooks)"]
  end

  subgraph Cloud["Cloud Storage Mirror"]
    C["Home: ~/My Drive (Google Drive Mirror)\nPro: ~/Library/CloudStorage/OneDrive-*"]
  end

  subgraph Agents["Installed AI Agents"]
    A["Antigravity / agy (~/.gemini)\nClaude Code (~/.claude)\nClaude Desktop\nCodex (~/.agents, ~/.codex)"]
  end

  D -->|writes| P
  D -->|executes on `theme`| TD
  D -->|executes on `dots-doctor`| DD
  D <-->|~/.ssh -> dot-ssh| C

  SB -.->|reads| P
  SB -->|drops obsidian-theme| TD
  SB -->|drops second-brain| DD
  SB <-->|vault -> second-brain| C
  SB -->|non-destructive merge| A

  AS -->|drops agent-skills| DD
  AS -->|non-destructive merge| A

  VPN -.->|reads| P
  VPN -->|drops lab-vpn| DD
  VPN <-->|encrypted .enc backups| C
```

*(Optional companion repo: **`wiki-brain`** adds a local Wikipedia-style reader/distiller over `<vault>/05-Wiki/` and registers `~/.config/dotfiles/doctor.d/wiki-brain`.)*

## 2. Repo Ownership & Strict Boundaries

When an agent is asked to add a feature, fix a bug, or change configuration, **edit only the owning repository**:

| Repo | Primary Responsibility | Key Entrypoints | Must NEVER Contain |
| --- | --- | --- | --- |
| **`dotfiles`** | macOS preferences & debloat, Homebrew bundles (`Brewfile`, `Brewfile.apps`), shell/terminal/editor configs (`zsh`, `ghostty`, `starship`, `nvim`, `git`), 24-theme switcher (`bin/theme`), `~/.ssh -> <Cloud>/dot-ssh`, optional prompted LAN `~/network-share` | `install.sh`, `bin/theme`, `bin/dots-sync`, `bin/dots-doctor`, `bin/apply-app-configs`, `tests/run-all.sh` | Obsidian vault or notes, AI skills/rules, WireGuard tunnel configs, secrets, tokens, or hardcoded LAN IPs |
| **`second-brain`** | Code-only knowledge engine: links gitignored `vault -> <Cloud>/second-brain`, seeds missing templates, registers Obsidian vault, installs `second-brain` MCP server, `/adr` & `/wrap` skills, and auto-index/session hooks | `install.sh`, `bin/second-brain-sync.py`, `bin/obsidian-theme.py`, `bin/second-brain-doctor`, `bin/config-merge.py`, `tests/install.test.sh` | Personal Markdown notes, PARA folders (`00-Inbox`–`05-Wiki`), `.obsidian/`, secrets, or IPs |
| **`agent-skills`** | Portable public AI toolkit: curated `SKILL.md` skills, custom subagents (`codebase-mapper`, `investigator`, `verifier`), global rules (`definition-of-done.md`), and `impeccable` hooks across Gemini/Claude/Codex | `install.sh`, `bin/config-merge.py`, `bin/agent-skills-doctor`, `tests/install.test.sh` | Personal vault paths, Second Brain MCP/skills, secrets, or tokens |
| **`lab-vpn`** | Standalone macOS Swift/SwiftUI WireGuard menu bar app (`Lab VPN.app`) with root launchd helper for password-free tunnel control and encrypted cloud backup restore | `install.sh`, `build.sh`, `test.sh`, `bin/lab-vpn-doctor` | `.conf` or `.enc` tunnel files, private keys, passphrases, or real home-lab LAN IPs / public keys |

## 3. Auto-Bonding Seams Contract

Sibling repos never import internal scripts from `dotfiles` and never require `dotfiles` to be installed first. They coordinate through three filesystem contracts under `~/.config/dotfiles/`:

1. **`~/.config/dotfiles/profile`** (shell `KEY="VALUE"` format, written by `dotfiles/install.sh`):
   - `PROFILE="home"` or `"pro"`
   - `CLOUD_PROVIDER="gdrive"` or `"onedrive"`
   - `CLOUD_ROOT="<path>"` (e.g., `~/My Drive` on Home; `~/Library/CloudStorage/OneDrive-...` on Pro)
   - Consumed by `second-brain` (to locate `<Cloud>/second-brain`), `lab-vpn` (to locate `<Cloud>/lab-vpn`), and `dots-doctor`.
2. **`~/.config/dotfiles/theme.d/*`** (executable hooks run by `bin/theme`):
   - Invoked with the active theme palette arguments whenever `theme <name>` runs (bypassed if `THEME_NO_HOOKS=1`).
   - Example: `second-brain` links `theme.d/obsidian-theme -> bin/obsidian-theme.py` to live-recolor Obsidian CSS snippets and Graph View colors.
3. **`~/.config/dotfiles/doctor.d/*`** (executable health checks run by `bin/dots-doctor`):
   - Exit `0` = healthy, non-zero = warning surfaced in `dots-doctor` summary.
   - Registered by `second-brain`, `agent-skills`, `lab-vpn` (and optional `wiki-brain`).

## 4. Home Setup vs. Pro Setup

`dotfiles/install.sh` selects the profile in Step 0 (`DOTFILES_PROFILE=home|pro`):

| Aspect | **Home Setup** (Personal Mac) | **Pro Setup** (Work Mac) |
| --- | --- | --- |
| **Cloud Storage** | Installs Google Drive cask, configures Mirror Files, verifies real local APFS `~/My Drive` (rejects Stream-only stubs) | Skips installing Google Drive/OneDrive; auto-detects pre-installed `~/Library/CloudStorage/OneDrive*` |
| **SSH Keys** | `~/.ssh -> ~/My Drive/dot-ssh` (`chmod 700/600`) | `~/.ssh -> <OneDrive>/dot-ssh` (`chmod 700/600`) |
| **Git & GitHub** | Machine-local `~/.config/git/local` + personal GitHub account via `gh` | Machine-local `~/.config/git/local` + **single Work GitHub account** via `gh` (work account is a collaborator on all 4 repos — **no** `includeIf` or `github-personal` SSH alias workarounds) |
| **Brewfile Defaults** | Standard personal apps marked; AI CLIs (`claude`, `codex`, etc.) & `onedrive` unmarked | Excludes `google-drive`; also leaves `google-chrome`, `mailspring`, `microsoft-teams` unmarked by default |
| **LAN Network Share** | Optional prompted SMB share (`~/network-share`), IP saved only in `~/.local/state/dotfiles/network-share-host` | Same — optional, prompted, never hardcoded in Git |
| **Second Brain Vault** | `~/Developer/second-brain/vault -> ~/My Drive/second-brain` | `~/Developer/second-brain/vault -> <OneDrive>/second-brain` |

## 5. Multi-Agent Non-Destructive Coexistence

Both `second-brain` and `agent-skills` wire into the same agent directories on every Mac. They **must never clobber each other or user customizations**:

| Target Path | `agent-skills` Owns | `second-brain` Owns | Mechanism |
| --- | --- | --- | --- |
| `~/.gemini/GEMINI.md` | `<!-- BEGIN:agent-skills -->` block | *(not modified)* | Atomic marked-block merge (`config-merge.py`) |
| `~/.gemini/config/rules/` | `definition-of-done.md` | `second-brain.md` | Per-file symlinks |
| `~/.gemini/config/skills/` | Curated portable skills | `adr`, `wrap` | Per-skill symlinks (never link parent `skills/` dir) |
| `~/.gemini/config/agents/` | Custom subagents | *(not modified)* | Per-file symlinks |
| `~/.gemini/config/hooks.json` | `impeccable` key | `second-brain-auto` key | Atomic JSON key merge |
| `~/.gemini/config/mcp_config.json` | *(not modified)* | `second-brain` key | Atomic JSON key merge (preserves `blender`, etc.) |
| `~/.claude/CLAUDE.md` | `<!-- BEGIN:agent-skills -->` block | `<!-- BEGIN:second-brain -->` block | Separate marked blocks in a real file |
| `~/.claude/skills/` | Curated portable skills | `adr`, `wrap` | Per-skill symlinks |
| `~/.claude.json` & Claude Desktop | *(not modified)* | `second-brain` MCP key | Atomic JSON key merge |
| `~/.agents/skills/` & `~/.codex/AGENTS.md` | Curated skills + `agent-skills` block | `adr`, `wrap` + `second-brain` block | Per-skill symlinks + separate marked blocks |

## 6. Standard Workflows

### A. Fresh Mac Bootstrap Order

Each repo works standalone, but the recommended order lets sibling installers auto-detect `~/.config/dotfiles/profile` with zero extra prompts:

1. **`dotfiles`**: `curl -fsSL https://raw.githubusercontent.com/gmarques-x/dotfiles/main/install.sh | bash` (sets profile, cloud root, `~/.ssh`, Git/GitHub, apps, macOS defaults, theme).
2. **`second-brain`**: clone to `~/Developer/second-brain` and run `./install.sh` (links cloud vault, registers Obsidian, wires MCP + `/adr` + `/wrap` + hooks, registers `theme.d` & `doctor.d`).
3. **`agent-skills`**: clone to `~/Developer/agent-skills` and run `./install.sh` (links skills/subagents/rules/hooks non-destructively, registers `doctor.d`).
4. **`lab-vpn`**: clone to `~/Developer/lab-vpn` and run `./install.sh` (builds `Lab VPN.app`, restores encrypted tunnel backup from `<Cloud>/lab-vpn`, registers `doctor.d`).
5. **Verify entire workstation**: run `dots-doctor`.

### B. Everyday AI Agent Session Lifecycle

1. **Recall first:** Read `~/Developer/second-brain/vault/01-Projects/<repo>/overview.md`, `decisions.md`, recent `04-Sessions/`, and this guide before planning or debugging.
2. **Edit in the owning repo:** Keep changes scoped strictly to the right repository and obey its `AGENTS.md` rules and tests.
3. **Verify before claiming done:** Run the repo's test suite (`bash tests/run-all.sh` for `dotfiles`, `python3 -B tests/*.test.py` + `bash tests/install.test.sh` for `second-brain`, `bash tests/install.test.sh` for `agent-skills`, `./test.sh` for `lab-vpn`), plus `dots-doctor` when changing bonding seams. Complete the 4-step Definition of Done review (edge cases, hygiene, scope, verification).
4. **Commit & push only on explicit request:** Never run `git push` or destructive system commands unless asked.
5. **Capture durable knowledge:** Use `/adr` for significant architectural trade-offs, update `01-Projects/<repo>/overview.md` when architecture/commands change, and run `/wrap` at the end of substantial sessions.

### C. Syncing, Theming & Diagnostics

- **`dots-sync`**: Syncs `dotfiles` across Macs (commits local tweaks, rebases, pushes, re-applies changed configs).
- **`theme` (`bin/theme`)**: Switches all 24 themes + wallpapers across desktop/terminal/editors and triggers `~/.config/dotfiles/theme.d/*` (including Obsidian).
- **`dots-doctor`**: Read-only health check across `dotfiles` and every registered `~/.config/dotfiles/doctor.d/*` hook.
- **Vault sync**: Automatic and continuous via Google Drive Mirror (Home) or OneDrive (Pro) — no manual vault Git push needed.
