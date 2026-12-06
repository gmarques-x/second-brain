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
- `templates/` — Generic starter templates seeded into an empty vault (never overwrites existing notes)
- `integrations/` — Portable AI agent integrations (`skills/adr`, `skills/wrap`, `rules/second-brain.md`, `hooks/second-brain.json`, `instructions/block.md`)
- `tests/` — Automated unit & sandboxed installer tests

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
