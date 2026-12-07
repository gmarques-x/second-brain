---
trigger: always_on
description: "Consult the Second Brain vault (~/Developer/second-brain/vault) before planning features or debugging, follow vault conventions, and respect the 4-repo modular ecosystem workflow."
---

# Second Brain Recall, Capture & 4-Repo Workflow Rule

Your local Markdown Second Brain vault lives at `~/Developer/second-brain/vault` (symlinked to `VAULT_DIR` in `~/.config/second-brain/config`, backed by Google Drive Mirror on Home Macs or OneDrive on Pro Macs).

- **Local vs. Web/Mobile AI:** Local agents read and write the vault directly at local SSD speed (zero lag), while Google Drive Mirror (Home) or OneDrive (Pro) keeps it continuously synced in the cloud for web and mobile AI tools (Gemini, ChatGPT, Claude).

## The 4-Repo Modular Ecosystem

Four independent, public repositories under `~/Developer/` work together via lightweight auto-bonding seams (each also works standalone):

1. **`dotfiles` (`~/Developer/dotfiles`)** — Pure macOS OS, shell, terminal, desktop apps, and 24-theme foundation (`install.sh`, `bin/theme`, `bin/dots-doctor`, `bin/dots-sync`). Owns the **Home** (Google Drive Mirror) vs **Pro** (pre-installed OneDrive + single Work GitHub account) profile at `~/.config/dotfiles/profile` (`PROFILE`, `CLOUD_PROVIDER`, `CLOUD_ROOT`) and executes drop-in hooks in `~/.config/dotfiles/theme.d/*` and `~/.config/dotfiles/doctor.d/*`.
2. **`second-brain` (`~/Developer/second-brain`)** — **Code-only** Obsidian & cross-agent knowledge engine (**zero personal data in Git**). Links gitignored `vault -> <Cloud>/second-brain`, wires the `second-brain` MCP server, `/adr` & `/wrap` skills, auto-index/session hooks, and bonds into `dotfiles` via `theme.d/obsidian-theme` and `doctor.d/second-brain`.
3. **`agent-skills` (`~/Developer/agent-skills`)** — Portable public AI toolkit (skills, subagents, global rules like `definition-of-done.md`, and hooks) installed non-destructively into Antigravity/Gemini (`~/.gemini`), Claude Code (`~/.claude`), and Codex (`~/.agents`, `~/.codex`), bonding into `dotfiles` via `doctor.d/agent-skills`.
4. **`lab-vpn` (`~/Developer/lab-vpn`)** — Standalone macOS Swift/SwiftUI WireGuard menu bar app + root launchd helper (`Lab VPN.app`). Reads `~/.config/dotfiles/profile`, keeps encrypted `.enc` tunnel backups in `<Cloud>/lab-vpn` (zero keys/IPs in Git), and bonds into `dotfiles` via `doctor.d/lab-vpn`.

*(Optional companion: `wiki-brain` reads/writes `<vault>/05-Wiki/` and registers `doctor.d/wiki-brain`.)*

### Cross-Repo Boundaries & Workflow Rules

- **Strict repo ownership:** Never bleed features across repos (no Obsidian/vault notes or VPN configs in `dotfiles`; no personal notes or `.obsidian/` in `second-brain`; no personal vault paths in `agent-skills`; no keys, tokens, secrets, or real LAN IPs in any public repo).
- **Home vs Pro GitHub:** Home uses Google Drive Mirror + personal GitHub; Pro uses pre-installed OneDrive + a single Work GitHub account (added as collaborator on all 4 repos — no `includeIf` or SSH alias tricks).
- **Non-destructive agent coexistence:** `second-brain` and `agent-skills` both configure `~/.gemini`, `~/.claude`, and `~/.codex` using per-skill symlinks, atomic JSON key merges, and separate marked blocks (`<!-- BEGIN:second-brain -->` vs `<!-- BEGIN:agent-skills -->`). Never overwrite whole config files or skill folders.
- **Unified health & theming:** Run `dots-doctor` to check `dotfiles` plus every bonded repo (`doctor.d/*`), and `theme` to recolor the desktop plus bonded hooks (`theme.d/*`).
- **Full architecture & runbook:** Read `~/Developer/second-brain/vault/AGENTS.md` and `~/Developer/second-brain/vault/02-Areas/four-repo-workflow.md` for full diagrams, file contracts, install order, and troubleshooting.

## Before Planning or Debugging

1. Check `~/Developer/second-brain/vault/01-Projects/<repo-name>/` (matching the active repository folder) for:
   - `overview.md` — architecture, goals, and key commands
   - `decisions.md` and `adr-*.md` — past Architecture Decision Records
   - `artifacts/` — previously approved plans and design specs
2. Search recent session logs in `~/Developer/second-brain/vault/04-Sessions/` and relevant notes in `02-Areas/` (including `02-Areas/four-repo-workflow.md`) or `03-Resources/` using the `second-brain` MCP server (or `rg` / `fd`).
3. Briefly note any relevant prior decisions or context you find before proposing a new plan.

## Automatic Capture & Knowledge Maintenance

- Lifecycle hooks automatically register every project folder under `~/Developer/` in `~/Developer/second-brain/vault/01-Projects/` and log completed Antigravity and `agy` conversations into `04-Sessions/YYYY-MM/`.
- Whenever a conversation uncovers durable knowledge—architecture changes, debugging root causes, environment setup, or reusable patterns—proactively update `01-Projects/<repo>/overview.md`, `02-Areas/`, or `03-Resources/` (and use `/adr` for architectural trade-offs, `/wrap` for curated session wrap-ups).

## Conventions & Safety

- Follow the vault map, naming conventions, and YAML frontmatter schema in `~/Developer/second-brain/vault/AGENTS.md`.
- Suggest `/adr` when a significant architectural trade-off is decided, and `/wrap` at the end of substantial work sessions.
- Never write secrets, API keys, tokens, passwords, private keys, or real LAN IPs into the Second Brain vault or any public repo.
