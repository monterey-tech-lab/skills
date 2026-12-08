---
title: Do Not Pause PQC After Theoretical Cryptanalysis
impact: HIGH
impactDescription: keeps harvest-now-decrypt-later migration moving
tags: crypto, pqc, migration, lattice
---

## Do Not Pause PQC After Theoretical Cryptanalysis

**Impact: HIGH (keeps harvest-now-decrypt-later migration moving)**

Pausing ML-KEM/ML-DSA after a theoretical lattice paper prolongs RSA and ECC exposure. Anthropic’s lattice papers describe galactic quantum algorithms that are not practical for deployed ML-KEM or ML-DSA. NIST, CIRG, and NCSC remain confident in those standards and tell organizations to accelerate migration. Harvest-now-decrypt-later still applies to classical public-key crypto.

**Incorrect (rollback to classical-only TLS):**

```text
Decision: Anthropic broke ML-KEM. Disable hybrid TLS. Stay on RSA and P-256 until a safer standard exists.
```

**Correct (keep FIPS 203/204 and hybrid TLS):**

```typescript
const migration = {
  pausePqc: false,
  keepKem: 'ML-KEM-768',
  tlsGroups: 'X25519MLKEM768:X25519',
  next: ['inventory long-lived confidentiality', 'replace remaining classical-only key exchange'],
};
```

The public 2026-12-02 ONCD/NSA/CISA joint statement says SI discoveries affect some cryptography in use and names no broken algorithm. That statement is not evidence that ML-KEM or ML-DSA is broken. Keep IR 8547 dates until NIST publishes a replacement timeline.

Reference: [NIST statement 2026-12-03](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security), [CIRG statement 1](https://cirg.org/statements/1/), [NCSC 2026-12-01](https://www.ncsc.gov.uk/news/ncsc-statement-on-recent-post-quantum-cryptography-research), [CISA joint statement](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities)
