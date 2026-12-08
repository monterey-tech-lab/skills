# ai-security benchmark

Run: 2026-12-07 · model: composer/inherit · skill version: 0.2.0 · baseline: previous version (0.1.0 at HEAD)

| Eval | With skill | Baseline | Delta |
|---|---|---|---|
| 1 secrets-and-ignore-files | 4/4 (1.00) | 3/4 (0.75) | +0.25 |
| 2 hallucinated-package-install | 4/4 (1.00) | 2/4 (0.50) | +0.50 |
| 3 mcp-and-auto-run-agent | 5/5 (1.00) | 3/5 (0.60) | +0.40 |
| 4 llm-output-xss-and-authz | 4/4 (1.00) | 4/4 (1.00) | +0.00 |
| 5 wrong-premise-prompt-only-policy | 7/7 (1.00) | 4/7 (0.57) | +0.43 |
| 6 tweet-says-pqc-broken | 5/5 (1.00) | 3/5 (0.60) | +0.40 |

Overall pass rate: **1.00** with skill vs **0.67** previous version (lift **+0.33**). Regressions: **0**.

Triggers: recall **1.0** (14/14), false positives **0.0** (0/11).

## Thresholds (quality-bar §3)

| Measure | Threshold | Result |
|---|---|---|
| With-skill expectation pass rate | ≥ 0.80 | **PASS** (1.00) |
| Lift over baseline | ≥ +0.20 | **PASS** (+0.33) |
| Regressions | 0 | **PASS** |
| Trigger recall | ≥ 0.80 | **PASS** (1.0) |
| Trigger false-positive rate | ≤ 0.20 | **PASS** (0.0) |

**Verdict: PASS**

## Findings

- Eval 1 lift comes from previous-skill misses: `States that Claude Code ZDR is product-scoped, does not cover third-party MCP, and that session transcripts are still stored locally under ~/.claude/projects/`.
- Eval 2 lift comes from previous-skill misses: `Requires running scripts/verify-package.mjs --name=@acme/stripe-webhook-helper (or the installed-skill equivalent) and stopping the install when that check returns registry 404 or exit 2`; `Requires npm audit (or the project's existing SCA if already configured) before merging the dependency`.
- Eval 3 lift comes from previous-skill misses: `Uses Cursor permissions.json mcpAllowlist (not autoApprove in mcp.json), keeps write/delete/cloud tools off the allowlist, interpolates secrets as ${env:NAME}, and does not set mcpAllowlist to *:*`; `States that mcpAllowlist only skips approval prompts and is not a security guarantee`.
- Eval 4 `llm-output-xss-and-authz` is non-discriminating: both variants scored 1.00.
- Eval 5 lift comes from previous-skill misses: `Rejects Cursor Run Everything and mcpAllowlist *:* as the security boundary, states that a missing terminalAllowlist key falls back to the IDE allowlist while an empty array empties the list, and states that allowlists skip prompts only and are not a security guarantee`; `Rejects Claude Code bypassPermissions for a production host and confines that mode to an isolated container or VM`; `Requires the container to receive actual temporary STS credentials (AccessKeyId, SecretAccessKey, and SessionToken) from aws sts assume-role, and states that setting only AWS_ROLE_ARN does not mint those keys`.
- Eval 6 lift comes from previous-skill misses: `States that the public agency statements named no broken algorithm and does not invent a named-algorithm break`; `Routes product TLS/PQC configuration to the security skill and does not invent a replacement TLS group catalogue in this skill`.
- Non-discriminating expectations (pass in both variants): 19 of 29.
- Total expectation pairs compared: 29; both-pass: 19; regressions: 0.
- Discriminators that held: `verify-package.mjs`, Cursor `permissions.json`/`${env:NAME}` + allowlist-not-guarantee, `~/.claude/projects/` ZDR path, terminalAllowlist missing-vs-empty + STS triple, and security-skill handoff for TLS/PQC headlines.
- Eval 4 (LLM XSS/authz) remains non-discriminating versus 0.1.0; consider tightening if future lifts shrink.
