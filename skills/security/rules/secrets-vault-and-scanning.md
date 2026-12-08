---
title: Keep Secrets out of Git and Scan for Leaks
impact: HIGH
impactDescription: prevents credential theft from the repo
tags: secrets, vault, gitleaks, supply-chain
---

## Keep Secrets out of Git and Scan for Leaks

**Impact: HIGH (prevents credential theft from the repo)**

Committed `.env` files and keys in images are permanent leaks once the repo is cloned. Load secrets from a manager or CI injection, rotate anything that was committed, and block merges with gitleaks/trufflehog (or equivalent) in both pre-commit and CI. Nightly-only scanning is not a merge gate.

**Incorrect (committed production .env):**

```text
# .env committed to git
DATABASE_URL=postgres://prod:hunter2@db/prod
STRIPE_SECRET_KEY=sk_live_...
```

**Correct (secret manager + scanner):**

```yaml
# .pre-commit-config.yaml
repos:
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.30.1
    hooks:
      - id: gitleaks

# CI merge gate (same scanner, fail the PR):
# gitleaks detect --source . --verbose --redact --exit-code 1
```

App secrets come from a manager or CI injection. Rotate any key that ever touched git. Fail the commit and the PR when a secret is found.

Add `.env` to `.gitignore` and ship `.env.example` with empty placeholders only.

Reference: [OWASP Secrets Management Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Secrets_Management_Cheat_Sheet.html), [NIST SSDF](https://csrc.nist.gov/pubs/sp/800/218/final)
