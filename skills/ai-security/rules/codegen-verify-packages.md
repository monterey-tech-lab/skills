---
title: Verify AI-Suggested Packages Before Install
impact: CRITICAL
impactDescription: blocks slopsquatting malware
tags: codegen, supply-chain, slopsquatting, npm
---

## Verify AI-Suggested Packages Before Install

**Impact: CRITICAL (blocks slopsquatting malware)**

Models hallucinate package names. Attackers register those names (slopsquatting). Never `npm install` or `pip install` from a suggestion alone. Run the skill's `scripts/verify-package.mjs` against the official registry, check publisher signals, then pin an exact version.

**Incorrect (blind install from the model):**

```bash
npm install @acme/stripe-webhook-helper@latest
# because the agent said so
```

**Correct (registry check then pin):**

```bash
node <skill-dir>/scripts/verify-package.mjs --name=@acme/stripe-webhook-helper
# For pip: node <skill-dir>/scripts/verify-package.mjs --ecosystem=pypi --name=<pkg>
# Exit 2 on registry 404 → stop. Existence alone is not trust.
# Use the JSON fields: latest, maintainers, created, modified, repository, downloads.
# Pin the exact `latest` (or chosen) version from that JSON. Do not install a different
# package name than the one the registry check just verified.
npm install @acme/stripe-webhook-helper@VERSION_FROM_JSON --save-exact
npm audit --omit=dev
```

Repeated hallucinations are common across runs—do not retry install hoping the name becomes real.

Reference: [Socket: slopsquatting](https://socket.dev/glossary/slopsquatting), [OWASP Secure Coding with AI](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html)
