# Second Brain — Vault Map & Agent Guide

Local Markdown Second Brain vault synced continuously via Cloud Storage (**Google Drive Mirror** on Home Macs or **OneDrive** on Pro Macs) and linked at `~/Developer/second-brain/vault`, shared across Obsidian, local AI agents (Antigravity / `agy`, Claude Code, Claude Desktop, Codex), and web/mobile AI tools.

## Vault Map (Developer PARA)

- `00-Inbox/` — Quick raw captures, scratch notes, and unfiled links/ideas. Triage regularly into Projects, Areas, or Resources.
- `01-Projects/<repo-name>/` — Active initiatives and repositories (matching `~/Developer/<repo-name>`). Each project folder contains:
  - `overview.md` — Goals, architecture summary, links, key commands, and current status.
  - `decisions.md` — Chronological log and index of Architecture Decision Records (ADRs), linking to `adr-NNNN-<slug>.md` files in the same folder.
  - `artifacts/` — Archived plans, design specs, diagrams, and approved artifacts.
- `02-Areas/` — Ongoing responsibilities and cross-repo architecture guides (e.g., `02-Areas/four-repo-workflow.md`, `macos`, `homelab`, `career`, `learning`).
- `03-Resources/` — Reusable references, runbooks, snippets, patterns, and `templates/`.
- `04-Sessions/YYYY-MM/` — Monthly folders of dated session logs (`YYYY-MM-DD-<project>-<slug>.md`) written by `/wrap` or automatic session hooks.
- `05-Wiki/` — Distilled evergreen Wikipedia-style guides maintained via `/wiki` (optional `wiki-brain` companion).

## How the 4 Repositories Work Together

Four independent, public repositories under `~/Developer/` form the workstation ecosystem. Full architecture diagrams, file contracts, and runbooks live in [[02-Areas/four-repo-workflow|4-Repo Ecosystem & Workflow]].

```mermaid
flowchart TB
  Profile["~/.config/dotfiles/profile\n(PROFILE · CLOUD_PROVIDER · CLOUD_ROOT)"]
  ThemeD["~/.config/dotfiles/theme.d/*"]
  DoctorD["~/.config/dotfiles/doctor.d/*"]
  Cloud["Cloud Storage\nHome: ~/My Drive (Mirror)\nPro: OneDrive"]

  Dotfiles["1. dotfiles\nOS · Shell · Apps · 24 Themes"] -->|writes| Profile
  Dotfiles -->|executes| ThemeD
  Dotfiles -->|executes| DoctorD
  Dotfiles <-->|~/.ssh -> dot-ssh| Cloud

  SB["2. second-brain (code-only)\nObsidian · MCP · /adr · /wrap · Hooks"] -.->|reads| Profile
  SB -->|registers obsidian-theme| ThemeD
  SB -->|registers second-brain| DoctorD
  SB <-->|vault -> second-brain| Cloud

  Skills["3. agent-skills\nPortable Skills · Subagents · Rules"] -->|registers agent-skills| DoctorD

  VPN["4. lab-vpn\nWireGuard Menu Bar App + Helper"] -.->|reads| Profile
  VPN -->|registers lab-vpn| DoctorD
  VPN <-->|encrypted .enc backups| Cloud
```

| Repo | Owns | Must NEVER Contain | Bonding Seams |
| --- | --- | --- | --- |
| **`dotfiles`** | macOS settings/debloat, Homebrew bundles, zsh/Ghostty/Neovim configs, 24-theme switcher (`theme`), `dots-sync`, `dots-doctor`, `~/.ssh -> <Cloud>/dot-ssh`, optional prompted LAN `~/network-share` | Obsidian/vault notes, AI skills/rules, WireGuard configs, secrets, or hardcoded LAN IPs | Writes `~/.config/dotfiles/profile`; runs `theme.d/*` & `doctor.d/*` |
| **`second-brain`** | Code-only installer, Obsidian registration, `second-brain` MCP, `/adr` & `/wrap` skills, auto-index/session hooks, starter vault templates | Personal notes, PARA folders (`00-Inbox`–`05-Wiki`), `.obsidian/`, secrets, or IPs | Reads `profile`; drops `theme.d/obsidian-theme` & `doctor.d/second-brain` |
| **`agent-skills`** | Portable `SKILL.md` skills, subagents, global rules (`definition-of-done.md`), and hooks for Antigravity/Gemini, Claude Code, and Codex | Personal vault paths, Obsidian/MCP config, secrets, or tokens | Drops `doctor.d/agent-skills`; coexists non-destructively with `second-brain` |
| **`lab-vpn`** | macOS Swift/SwiftUI WireGuard menu bar app (`Lab VPN.app`), root launchd helper, encrypted backup restore | `.conf`/`.enc` tunnel files, private keys, passphrases, or real home-lab IPs | Reads `profile`; drops `doctor.d/lab-vpn` |

- **Home vs Pro Profiles:** **Home** uses Google Drive Mirror (`~/My Drive`) + personal GitHub; **Pro** uses pre-installed OneDrive + a single **Work GitHub** account (added as collaborator on all 4 repos — no dual-GitHub `includeIf` or SSH alias workarounds).
- **Non-Destructive Multi-Agent Coexistence:** `second-brain` and `agent-skills` share `~/.gemini`, `~/.claude`, and `~/.codex` via per-skill symlinks, atomic JSON key merges, and separate marked blocks (`<!-- BEGIN:second-brain -->` vs `<!-- BEGIN:agent-skills -->`). Never overwrite whole agent config files or skill directories.

## Naming Conventions

- Use lowercase `kebab-case.md` for all note filenames.
- **Project folders**: match the repository directory name under `~/Developer/<repo-name>`.
- **Session logs**: `04-Sessions/YYYY-MM/YYYY-MM-DD-<project>-<slug>.md` (use `general` for `<project>` when cross-repo or non-project).
- **ADRs**: `01-Projects/<repo-name>/adr-NNNN-<slug>.md` (4-digit zero-padded sequence, e.g., `adr-0001-local-markdown-vault.md`), indexed in `01-Projects/<repo-name>/decisions.md`.

## YAML Frontmatter Schema

Every Markdown note in this vault (except `AGENTS.md`) starts with this frontmatter block:

```yaml
---
title: "Short descriptive title"
type: project | area | resource | session | adr | inbox | wiki
status: active | draft | accepted | superseded | archived
project: <repo-name>        # optional; omit if global
created: YYYY-MM-DD
updated: YYYY-MM-DD
tags:
  - tag-one
---
```

### Templates

- Project overview: `01-Projects/_template/overview.md`
- Project decisions index: `01-Projects/_template/decisions.md`
- Session log: `03-Resources/templates/session.md`
- ADR: `03-Resources/templates/adr.md`
- 4-Repo Workflow Guide: `02-Areas/four-repo-workflow.md`

## Agent Capture & Recall Protocol

1. **Before planning or debugging**: Search the vault (with the `second-brain` MCP server or `rg`/`fd`), checking `01-Projects/<repo>/overview.md`, `01-Projects/<repo>/decisions.md`, `02-Areas/four-repo-workflow.md`, and recent notes in `04-Sessions/`.
2. **During work**: Respect repo ownership boundaries; capture significant architectural trade-offs with `/adr`.
3. **At session end**: Run `/wrap` to log verified changes, commands/outputs, and follow-ups in `04-Sessions/YYYY-MM/` and archive approved artifacts into `01-Projects/<repo>/artifacts/`.
4. **Local Speed, Cloud Sync**: Local agents read and write the local vault directly at SSD speed; Google Drive Mirror or OneDrive keeps the vault mirrored automatically for web and mobile AI tools.
5. **Safety**: Never store secrets, API tokens, passwords, private keys, or real LAN IPs in this vault or any public repo.
