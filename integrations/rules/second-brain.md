---
trigger: always_on
description: "Consult the Second Brain vault (~/Developer/second-brain/vault) before planning features or debugging, and follow vault conventions."
---

# Second Brain Recall & Capture Rule

Your local Markdown Second Brain vault lives at `~/Developer/second-brain/vault` (symlinked to the configured `VAULT_DIR` in `~/.config/second-brain/config`, backed by Google Drive Mirror or OneDrive).

- **Local vs. Web/Mobile AI:** Local agents read and write the vault directly at local SSD speed (zero lag), while Google Drive Mirror (Home) or OneDrive (Pro) keeps it continuously synced in the cloud for web and mobile AI tools (Gemini, ChatGPT, Claude).

## Before Planning or Debugging

1. Check `~/Developer/second-brain/vault/01-Projects/<repo-name>/` (where `<repo-name>` matches the active repository folder) for:
   - `overview.md` — architecture, goals, and key commands
   - `decisions.md` and `adr-*.md` — past Architecture Decision Records
   - `artifacts/` — previously approved plans and design specs
2. Search recent session logs in `~/Developer/second-brain/vault/04-Sessions/` and relevant notes in `02-Areas/` or `03-Resources/` using the `second-brain` MCP server (or `rg` / `fd` when available) for prior context, debugging findings, or trade-offs.
3. Briefly note any relevant prior decisions or context you find before proposing a new plan.

## Automatic Capture & Knowledge Maintenance

- Lifecycle hooks automatically register every project folder under `~/Developer/` in `~/Developer/second-brain/vault/01-Projects/` and log completed Antigravity and `agy` conversations into `04-Sessions/YYYY-MM/`.
- Whenever a conversation uncovers durable knowledge—such as architecture changes, debugging root causes, non-obvious environment setup, or reusable patterns—proactively update `01-Projects/<repo>/overview.md`, `02-Areas/`, or `03-Resources/` (and use `/adr` for architectural trade-offs, `/wrap` for curated session wrap-ups).

## Conventions & Safety

- Follow the vault map, naming conventions, and YAML frontmatter schema in `~/Developer/second-brain/vault/AGENTS.md`.
- Suggest `/adr` when a significant architectural trade-off is decided, and `/wrap` at the end of substantial work sessions.
- Never write secrets, API keys, tokens, passwords, or private keys into the Second Brain vault.
