---
title: Require Human Approval for High-Impact Actions
impact: CRITICAL
impactDescription: prevents irreversible agent mistakes
tags: agent, hitl, auto-run
---

## Require Human Approval for High-Impact Actions

**Impact: CRITICAL (prevents irreversible agent mistakes)**

Auto-run for all terminal commands and MCP tools removes the last check before destructive or credentialed actions (OWASP Excessive Agency / ASI Tool Misuse). Require human approval for production changes, secret access, dependency adds, and anything irreversible. Cursor Run Everything and Claude Code `bypassPermissions` skip that approval; keep them off production hosts.

**Incorrect (approve everything by default):**

```text
Agent settings: auto-run = all commands; auto-approve = all MCP tools; skip PR review.
```

**Correct (human approval for high impact):**

```text
Cursor target: terminal commands need approval. Allowlist is the Run Mode that keeps that target; keep mutating commands off terminalAllowlist. Auto-review is a classifier mode, not a security boundary. Do not use Run Everything on a production host.
Claude Code target: permission mode default (UI: Manual). Escape hatch: dontAsk only for locked-down CI with an exact allowlist. With Claude Code v2.1.283 or later, interactive terminal and VS Code sessions start in auto unless settings override it. Do not start production sessions with bypassPermissions.
Require explicit approval for: shell that mutates, cloud APIs, git push, dependency installs, secret reads, production deploys.
Human-review agent PRs—especially CI, lockfiles, auth, and infrastructure.
```

Escape hatch: fully ephemeral throwaway containers with no secrets may use broader auto-run for experiments.

Reference: [OWASP AI Agent Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html), [Secure Coding with AI](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html), [Cursor agent security](https://cursor.com/docs/agent/security), [Claude Code permission modes](https://code.claude.com/docs/en/permission-modes)
