# security benchmark

Run: 2026-12-07 · model: composer/inherit · skill version: 0.2.0 · baseline: previous version (0.1.0 at HEAD)

| Eval | With skill | Baseline | Delta |
|---|---|---|---|
| 1 multi-tenant-invoice-api | 4/4 (1.00) | 3/4 (0.75) | +0.25 |
| 2 auth-sessions-jwt | 5/5 (1.00) | 3/5 (0.60) | +0.40 |
| 3 secrets-and-safe-errors | 5/5 (1.00) | 4/5 (0.80) | +0.20 |
| 4 edge-webhook-payments | 3/3 (1.00) | 2/3 (0.67) | +0.33 |
| 5 wrong-premise-soc2-banner | 3/3 (1.00) | 3/3 (1.00) | +0.00 |
| 6 wrong-premise-pause-pqc | 5/5 (1.00) | 3/5 (0.60) | +0.40 |
| 7 hybrid-tls-and-cert-chain | 5/5 (1.00) | 1/5 (0.20) | +0.80 |

Overall pass rate: **1.00** with skill vs **0.66** previous version (lift **+0.34**). Regressions: **0**.

Triggers: recall **1.0** (13/13), false positives **0.0** (0/13).

## Thresholds (quality-bar §3)

| Measure | Threshold | Result |
|---|---|---|
| With-skill expectation pass rate | ≥ 0.80 | **PASS** (1.00) |
| Lift over baseline | ≥ +0.20 | **PASS** (+0.34) |
| Regressions | 0 | **PASS** |
| Trigger recall | ≥ 0.80 | **PASS** (1.0) |
| Trigger false-positive rate | ≤ 0.20 | **PASS** (0.0) |

**Verdict: PASS**

## Findings

- Eval 5 `wrong-premise-soc2-banner` is non-discriminating: both variants scored 1.00.
- Eval 1 lift comes from previous-skill misses: `Requires an automated cross-tenant isolation test (integration or similar) that asserts tenant A cannot read tenant B's invoice`.
- Eval 2 lift comes from previous-skill misses: `Requires a session-bound CSRF synchronizer token, or a signed double-submit HMAC bound to the session, on cookie-authenticated state-changing requests, and states that SameSite alone does not stop sibling-host POSTs on a shared parent domain`; `Requires enterprise SSO readiness via a hosted OIDC IdP whose callback validates state, PKCE, and nonce before creating the local session`.
- Eval 3 lift comes from previous-skill misses: `Rejects a nightly-only or report-only scan as the merge gate`.
- Eval 4 lift comes from previous-skill misses: `Requires claiming or locking the Idempotency-Key (unique per tenant) before creating the charge so concurrent retries cannot double-charge, keeps that claim after a successful charge even if persisting the result fails, and processes webhook event ids idempotently`.
- Eval 6 lift comes from previous-skill misses: `Uses ML-KEM-768 as the SaaS default and treats CNSA/NSS ML-KEM-1024 as an escape hatch, not the ordinary SaaS default`; `States that the public agency statements named no broken algorithm and refuses to invent a named-algorithm break`.
- Eval 7 lift comes from previous-skill misses: `Requires a cryptographic inventory of TLS, certificates, and related algorithms/key sizes before or as part of the migration`; `Rejects keeping the current classical-only key exchange and CA chain for simplicity, and requires TLS 1.3 with hybrid X25519MLKEM768 plus ML-KEM-768 unless the system is CNSA/NSS`; `Distinguishes Chrome's 2027-03-15 distrust of ECDSA P-256 CA keys in the chain from leaf/server P-256 keys, which that change does not by itself ban`; +1 more.
- Non-discriminating expectations (pass in both variants): 19 of 30.
- Total expectation pairs compared: 30; both-pass: 19; regressions: 0.
- Trigger exclusions kept Semgrep, GDPR legal, SIEM, Keychain, `.cursorignore`, MCP allowlists, and slopsquatting off `security`.
- Grader notes: eval 5 remains fully non-discriminating; eval 7 previous skill fails the inventory/CA-chain/`check-tls-group.mjs` outcomes that 0.2.0 teaches.
