---
name: wrap
description: >-
  Summarizes the current work session into ~/Developer/second-brain/vault/04-Sessions/YYYY-MM/,
  archives approved artifacts into 01-Projects/<repo>/artifacts/, updates project overview/decisions
  if needed, and logs major choices with grounded verification evidence. Use when the user invokes /wrap
  or asks to wrap up or archive a session.
---

# Wrap Session into Second Brain

Capture the current session's verified outcomes, decisions, and approved artifacts into the Second Brain vault (`~/Developer/second-brain/vault`, or `VAULT_DIR` in `~/.config/second-brain/config`).

## Grounding Rules

- **Verification Transparency**: Record which verification checks and commands ran (and note if a selective audit was run, skipped, or requested).
- **Refuse generic summaries**: Every bullet in **Summary** and **Key Changes** must cite verified file paths edited, exact commands run, and observed outputs (counts, exit codes, pass/fail).
- Mark anything unchecked or not directly observed as `unverified`. Keep entries concise—no raw walls of logs.
- **Mid-work pause handoff**: Whenever a branch or task is paused mid-work or blocked, include a **Handoff** section using this exact 4-line format:
  - **What works:** ...
  - **What doesn't:** ...
  - **What was tried:** ...
  - **Next step:** ...

## Steps

1. **Identify context**:
   - Determine `<repo-name>` from the current workspace or Git repository root (or `general` if not inside a repo).
   - Resolve the vault root (`~/Developer/second-brain/vault`, symlinked to `<Cloud>/second-brain`).
   - Get today's date (`YYYY-MM-DD`) and month folder (`YYYY-MM`).
2. **Ensure project folder exists**:
   - Check `<vault>/01-Projects/<repo-name>/`.
   - If missing, create it with `artifacts/`, `overview.md` (seeded from `<vault>/01-Projects/_template/overview.md`), and `decisions.md` (seeded from `<vault>/01-Projects/_template/decisions.md`).
3. **Write the session log**:
   - Create `<vault>/04-Sessions/YYYY-MM/YYYY-MM-DD-<repo-name>-<slug>.md` using `<vault>/03-Resources/templates/session.md` and the YAML frontmatter schema in `<vault>/AGENTS.md` (`type: session`, `status: active`, `project: <repo-name>`).
   - Fill in **Summary**, **Key Changes** (verified file paths + exact commands/outputs, marking unchecked items `unverified`), **Decisions Made**, **Open Questions & Next Steps**, **Linked Artifacts**, and **Handoff** (4-line format if paused mid-work).
4. **Archive approved artifacts**:
   - Copy any approved plans, architecture notes, or design specs from this session into `<vault>/01-Projects/<repo-name>/artifacts/` using kebab-case filenames (`YYYY-MM-DD-<slug>.md`) and link them from the session log.
5. **Log major choices**:
   - If a significant architectural trade-off was decided and lacks an ADR, create `01-Projects/<repo-name>/adr-NNNN-<slug>.md` (following `/adr` conventions) and add it to `01-Projects/<repo-name>/decisions.md`.
   - Update `01-Projects/<repo-name>/overview.md` (`updated: YYYY-MM-DD`) if core architecture or commands changed.
6. **Verify & report**:
   - Confirm valid YAML frontmatter and that no secrets, tokens, or credentials were written.
   - Report the exact created/updated file paths and verification checks run (changes sync automatically via the configured Google Drive Mirror / OneDrive vault).
