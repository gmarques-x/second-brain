# Second Brain — Vault Map & Agent Guide

Local Markdown Second Brain vault (synced continuously via Google Drive Mirror or OneDrive, and linked at `~/Developer/second-brain/vault`), shared across Obsidian and local AI agents (Antigravity / `agy`, Claude Code, Claude Desktop, Codex).

## Vault Map (Developer PARA)

- `00-Inbox/` — Quick raw captures, scratch notes, and unfiled links/ideas. Triage regularly into Projects, Areas, or Resources.
- `01-Projects/<repo-name>/` — Active initiatives and repositories (matching `~/Developer/<repo-name>`). Each project folder contains:
  - `overview.md` — Goals, architecture summary, links, key commands, and current status.
  - `decisions.md` — Chronological log and index of Architecture Decision Records (ADRs), linking to `adr-NNNN-<slug>.md` files in the same folder.
  - `artifacts/` — Archived plans, design specs, diagrams, and approved artifacts.
- `02-Areas/` — Ongoing responsibilities without an end date (e.g., `macos`, `homelab`, `career`, `learning`).
- `03-Resources/` — Reusable references, runbooks, snippets, patterns, and `templates/`.
- `04-Sessions/YYYY-MM/` — Monthly folders of dated session logs (`YYYY-MM-DD-<project>-<slug>.md`) written by `/wrap` or automatic session hooks.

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
type: project | area | resource | session | adr | inbox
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

## Agent Capture & Recall Protocol

1. **Before planning or debugging**: Search the vault (with the `second-brain` MCP server or `rg`/`fd`), checking `01-Projects/<repo>/overview.md`, `01-Projects/<repo>/decisions.md`, and recent notes in `04-Sessions/`.
2. **During work**: Capture significant architectural trade-offs with `/adr`.
3. **At session end**: Run `/wrap` to log the session summary, outcomes, and follow-ups in `04-Sessions/YYYY-MM/` and archive approved artifacts into `01-Projects/<repo>/artifacts/`.
4. **Local Speed, Cloud Sync**: Local agents read and write the local vault directly at SSD speed; Google Drive Mirror or OneDrive keeps the vault mirrored automatically for web and mobile AI tools.
5. **Safety**: Never store secrets, API tokens, passwords, or private keys in this vault.
