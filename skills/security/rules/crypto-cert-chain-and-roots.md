---
title: Inventory Certificate Chains and Firmware Roots
impact: HIGH
impactDescription: prevents Chrome distrust and unupdatable device roots
tags: crypto, pki, chrome, procurement
---

## Inventory Certificate Chains and Firmware Roots

**Impact: HIGH (prevents Chrome distrust and unupdatable device roots)**

A leaf P-256 certificate can still fail in Chrome when any CA in the chain uses an ECDSA P-256 key. From 2027-03-15, Chrome intends to stop trusting TLS server certificates whose chain includes such a CA key. Separately, new hardware procurement should require updatable firmware-signing keys and roots of trust so PQC can ship later.

**Incorrect (check only the leaf key):**

```text
Leaf cert: ECDSA P-256
Chain: Intermediate CA also ECDSA P-256
Action: leave the chain; "P-256 leaves are still allowed"
```

**Correct (walk the chain and record procurement roots):**

```typescript
type CertHop = { subject: string; algorithm: string; role: 'leaf' | 'ca' };

function chainNeedsReplacement(hops: CertHop[]): boolean {
  return hops.some((hop) => hop.role === 'ca' && hop.algorithm === 'ECDSA-P-256');
}

const procurement = {
  firmwareSigningUpgradeable: true,
  rootOfTrustUpdatable: true,
};
```

Chrome encourages operators to move server keys off ECDSA P-256 as well, and to adopt `X25519MLKEM768`. The 2027-03-15 distrust rule itself is the CA-chain algorithm, not a published proof that P-256 is broken.

Reference: [Chrome Security blog 2026-12-03](https://blog.google/security/keeping-https-connections-safe-in-chrome/), [NSA PP-26-4956](https://www.aha.org/system/files/media/file/2026/12/national-security-agency-cybersecurity-advisory-immediate-actions-to-push-toward-post-quantum-december-2026.pdf)
