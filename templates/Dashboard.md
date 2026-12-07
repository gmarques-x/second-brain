---
title: "Second Brain Dashboard"
type: area
status: active
created: 2026-01-01
updated: 2026-01-01
tags:
  - dashboard
  - second-brain
---

# Second Brain Dashboard

- **3-Repo Ecosystem & Agent Workflow**: [[02-Areas/three-repo-workflow|3-Repo Workflow Guide]]
- Vault rules & schema: [[AGENTS|AGENTS.md]]
- Visual map: [[Second Brain Map.canvas|Second Brain Map (Canvas)]]
- Database views: [[Second Brain.base|Second Brain Database]]
- Graph View: press `⌘G` (nodes are color-coded by PARA folder & `#adr` tag, following `theme`)

## Capture, Recall & Cloud Sync Architecture

```mermaid
flowchart LR
  Agents["Local AI Agents (Antigravity · Claude · Codex)"] <-->|"second-brain MCP + rg/fd"| Vault["Local Vault (~/Developer/second-brain/vault)"]
  Agents -->|"/adr & /wrap + hooks"| Vault
  Obsidian["Obsidian (Graph · Canvas · Bases)"] <--> Vault
  Vault <-->|"Continuous Mirror (Google Drive Mirror / OneDrive)"| Cloud["Cloud Storage (Web & Mobile AI)"]
```

## Active Projects

![[Second Brain.base#Projects]]

## Architecture Decisions (ADRs)

![[Second Brain.base#Decisions (ADRs)]]

## Recent Sessions

![[Second Brain.base#Sessions]]
