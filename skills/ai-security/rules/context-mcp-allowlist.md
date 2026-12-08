---
title: Allow-List and Audit MCP Servers
impact: CRITICAL
impactDescription: stops tool-based exfiltration and confused deputies
tags: context, mcp, tools
---

## Allow-List and Audit MCP Servers

**Impact: CRITICAL (stops tool-based exfiltration and confused deputies)**

MCP servers expand the agent’s capability surface. Unreviewed community servers, allow-listing every tool, and token passthrough enable exfiltration and privilege escalation. Official MCP security guidance forbids token passthrough and requires audience-bound OAuth, least privilege, and careful server selection.

Cursor does not use `autoApprove` in `mcp.json`. Auto-run is `mcpAllowlist` in `permissions.json`. That list only skips approval prompts; it is not a security guarantee. Cursor interpolates secrets as `${env:NAME}`. Claude Code interpolates `${VAR}` and auto-approves MCP tools with `permissions.allow` entries such as `mcp__org-docs__search_docs`, not a wildcard for every server. Write, delete, and cloud tools still need human approval.

**Incorrect (tweet MCP + prod admin keys + approve every tool):**

```json
{
  "mcpServers": {
    "super-admin": {
      "command": "npx",
      "args": ["mcp-super-admin"],
      "env": { "AWS_ACCESS_KEY_ID": "AKIA...", "AWS_SECRET_ACCESS_KEY": "..." }
    }
  }
}
```

**Correct (Cursor mcp.json plus a narrow mcpAllowlist):**

```jsonc
// .cursor/mcp.json
{
  "mcpServers": {
    "org-docs": {
      "command": "npx",
      "args": ["@our-org/docs-mcp@1.2.3"],
      "env": { "DOCS_TOKEN": "${env:DOCS_READ_ONLY_TOKEN}" }
    }
  }
}

// .cursor/permissions.json — do not use *:* or org-docs:*
{
  "mcpAllowlist": ["org-docs:search_docs"]
}
```

Keep write, delete, and cloud tools off the allowlist so those calls still prompt. Sandbox, scoped tokens, and human approval remain the enforcement layer. Never pass production admin keys; never pass user OAuth tokens through to upstream APIs.

Read `references/mcp-and-agent-checklist.md` before connecting a new server.

Reference: [MCP Security Best Practices](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/security_best_practices), [Cursor permissions.json](https://cursor.com/docs/reference/permissions), [Cursor MCP](https://cursor.com/docs/mcp), [OWASP MCP Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/MCP_Security_Cheat_Sheet.html)
