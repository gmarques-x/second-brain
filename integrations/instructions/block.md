## Second Brain (Knowledge Vault)

Your local Markdown Second Brain vault lives at `~/Developer/second-brain/vault` (configured via `~/.config/second-brain/config`). Local agents read and write directly at local SSD speed, while Google Drive Mirror (Home) or OneDrive (Pro) keeps the vault continuously synced for web and mobile AI (Gemini, ChatGPT, Claude).

- **Before planning or debugging:** Check `~/Developer/second-brain/vault/01-Projects/<repo>/` (`overview.md`, `decisions.md`, `adr-*.md`, `artifacts/`) and search recent notes in `04-Sessions/`, `02-Areas/`, and `03-Resources/` via the `second-brain` MCP server or `rg`/`fd`.
- **During & after work:** Use `/adr` to record architectural trade-offs and `/wrap` to log curated session summaries and archive approved artifacts.
- **Vault conventions & safety:** Follow `~/Developer/second-brain/vault/AGENTS.md`. Never store secrets, API keys, tokens, passwords, or private keys in the vault.
