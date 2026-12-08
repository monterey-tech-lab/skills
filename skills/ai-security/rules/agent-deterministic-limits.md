---
title: Enforce Spend Caps, Loops, and Hooks Outside the Prompt
impact: HIGH
impactDescription: stops runaway cost and policy bypass
tags: agent, spend, hooks, kill-switch
---

## Enforce Spend Caps, Loops, and Hooks Outside the Prompt

**Impact: HIGH (stops runaway cost and policy bypass)**

System-prompt lines like “never rm -rf” are not enforceable. Prompt injection and confused agents bypass them. Put hard limits in the harness: max steps, max spend, pre-commit/hooks, and a kill switch that revokes keys and disables tools. Cursor Run Everything skips approval prompts. A missing `terminalAllowlist` key falls back to the IDE allowlist; an empty array makes the effective terminal allowlist empty. Allowlists skip prompts only and are not a security guarantee. Host approval modes live in `agent-human-in-the-loop`. Claude Code `bypassPermissions` is for isolated containers and VMs only.

**Incorrect (prompt-only policy):**

```text
System: never exfiltrate secrets or run rm -rf.
# No sandbox, no spend cap, no audit log, no kill switch.
```

**Correct (harness limits + host approval mode + kill switch):**

```yaml
agent:
  max_steps: 40   # illustrative starting cap; set from the task budget
  max_usd: 25     # illustrative starting cap; set from the spend budget
  require_approval: [shell.write, cloud.write, git.push]
  audit_log: append_only
kill_switch:
  revoke: [AGENT_API_KEY, CLOUD_ROLE]
  disable_tools: true
# Missing terminalAllowlist falls back to the IDE list;
# "terminalAllowlist": [] empties it. Allowlists skip prompts only.
# Host approval modes: follow agent-human-in-the-loop.
# Use bypassPermissions only in an isolated container or VM with no host secrets.
```

Reference: [OWASP GenAI LLM Top 10 2026](https://genai.owasp.org/resource/owasp-genai-llm-top-10-2026/), [AI Agent Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html), [Cursor permissions.json](https://cursor.com/docs/reference/permissions), [Claude Code permission modes](https://code.claude.com/docs/en/permission-modes)
