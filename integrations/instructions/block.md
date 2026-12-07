## Second Brain & 4-Repo Workflow

Your local Markdown Second Brain vault lives at `~/Developer/second-brain/vault` (configured via `~/.config/second-brain/config`). Local agents read and write directly at local SSD speed, while Google Drive Mirror (Home) or OneDrive (Pro) keeps the vault continuously synced for web and mobile AI (Gemini, ChatGPT, Claude).

- **4-Repo Modular Ecosystem (`~/Developer/`):**
  - `dotfiles` — Pure macOS OS/shell/apps/24-theme foundation; writes `~/.config/dotfiles/profile` (`PROFILE`, `CLOUD_PROVIDER`, `CLOUD_ROOT`) and runs `~/.config/dotfiles/{theme.d,doctor.d}/*` hooks. Home = Google Drive Mirror + personal GitHub; Pro = pre-installed OneDrive + single Work GitHub account (collaborator on all 4 repos).
  - `second-brain` — Code-only Obsidian & cross-agent knowledge engine (zero personal data in Git); links gitignored `vault -> <Cloud>/second-brain`, wires MCP + `/adr`/`/wrap` + hooks, and bonds via `theme.d/obsidian-theme` & `doctor.d/second-brain`.
  - `agent-skills` — Portable public skills, subagents, global rules, and hooks installed non-destructively alongside `second-brain` (per-skill symlinks, JSON key merges, separate `<!-- BEGIN:* -->` blocks); bonds via `doctor.d/agent-skills`.
  - `lab-vpn` — Standalone macOS Swift/SwiftUI WireGuard menu bar app + launchd helper; stores encrypted `.enc` backups in `<Cloud>/lab-vpn` and bonds via `doctor.d/lab-vpn`.
- **Before planning or debugging:** Check `~/Developer/second-brain/vault/01-Projects/<repo>/` (`overview.md`, `decisions.md`, `adr-*.md`, `artifacts/`), `02-Areas/four-repo-workflow.md`, and recent notes in `04-Sessions/` and `03-Resources/` via the `second-brain` MCP server or `rg`/`fd`.
- **During & after work:** Keep repo boundaries strict, verify with repo tests + `dots-doctor`, use `/adr` for architectural trade-offs, and run `/wrap` to log verified session summaries and archive approved artifacts.
- **Vault conventions & safety:** Follow `~/Developer/second-brain/vault/AGENTS.md`. Never store secrets, API keys, tokens, passwords, private keys, or real LAN IPs in the vault or any public repo.
