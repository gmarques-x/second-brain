# Second Brain — Repository Agent Guide

Code-only repository for the Obsidian & AI knowledge workflow (`gmarques-x/second-brain`).

> **PUBLIC REPOSITORY — ZERO PERSONAL DATA:** Personal notes, PARA folders (`00-Inbox`–`04-Sessions`), `.obsidian/`, secrets, tokens, and real IPs MUST NEVER be committed here. Your live vault lives in cloud storage (`<Cloud>/second-brain`), linked locally via the gitignored `vault` symlink.

## Repository Layout

- `install.sh` — Standalone Zen TUI installer (`--worker`, `--non-interactive`, `--vault <path>`, `--uninstall`)
- `bin/`
  - `install-tui.py` — Shared zero-dependency Zen TUI
  - `second-brain-sync.py` — Automatic `~/Developer` project indexer & Antigravity/`agy` session hook
  - `obsidian-theme.py` — Executable `dotfiles` `theme.d` hook for live Obsidian theming
  - `second-brain-doctor` — Executable `dotfiles` `doctor.d` health check
  - `config-merge.py` — Atomic, non-destructive JSON & Markdown marked-block merger
- `templates/` — Generic starter templates seeded into an empty vault (never overwrites existing notes), including `AGENTS.md` and `02-Areas/four-repo-workflow.md`
- `integrations/` — Portable AI agent integrations (`skills/adr`, `skills/wrap`, `rules/second-brain.md`, `hooks/second-brain.json`, `instructions/block.md`) that also teach agents the 4-repo modular ecosystem workflow
- `tests/` — Automated unit & sandboxed installer tests

## 4-Repo Modular Ecosystem

`second-brain` is one of 4 independent public repos under `~/Developer/` that auto-bond via `~/.config/dotfiles/{profile,theme.d,doctor.d}`:

1. **`dotfiles`** — Pure macOS OS/shell/apps/24-theme foundation; writes `~/.config/dotfiles/profile` (`PROFILE`, `CLOUD_PROVIDER`, `CLOUD_ROOT`) and executes `theme.d/*` and `doctor.d/*`. Home = Google Drive Mirror + personal GitHub; Pro = pre-installed OneDrive + single Work GitHub account (collaborator on all 4 repos).
2. **`second-brain`** (this repo) — Code-only Obsidian & cross-agent knowledge engine; reads `profile`, links gitignored `vault -> <Cloud>/second-brain`, wires MCP + `/adr`/`/wrap` + hooks, and drops `theme.d/obsidian-theme` & `doctor.d/second-brain`.
3. **`agent-skills`** — Portable public skills, subagents, global rules, and hooks installed non-destructively alongside `second-brain` (per-skill symlinks, JSON key merges, separate `<!-- BEGIN:* -->` blocks); drops `doctor.d/agent-skills`.
4. **`lab-vpn`** — Standalone macOS Swift/SwiftUI WireGuard menu bar app + launchd helper; reads `profile`, keeps encrypted `.enc` backups in `<Cloud>/lab-vpn`, and drops `doctor.d/lab-vpn`.

## Safe Commands

```bash
# Run Python unit tests (sync, theme hook, config merger)
for t in tests/*.test.py; do python3 -B "$t" -v || exit 1; done

# Run sandboxed installer & coexistence tests (uses temp HOME, never touches live configs)
bash tests/install.test.sh

# Verify zero personal vault files or secrets are tracked
git ls-files
```

## Non-Negotiable Rules

1. **Never commit personal vault data:** `vault` and `vault/` are gitignored; never add `00-Inbox/`, `01-Projects/`, `02-Areas/`, `03-Resources/`, `04-Sessions/`, or `.obsidian/` at the repo root.
2. **Non-destructive wiring only:** Always use per-skill symlinks (`adr`, `wrap`), JSON key merges (`second-brain`, `second-brain-auto`), and `<!-- BEGIN:second-brain -->` marked blocks so `agent-skills` and custom user configs coexist safely.
3. **Never overwrite existing vault notes:** Template seeding in `install.sh` must skip any file that already exists.
4. **Test in sandboxed temp `$HOME`:** Never mutate live `~/.gemini`, `~/.claude`, `~/.codex`, or `~/My Drive/second-brain` during automated tests.
