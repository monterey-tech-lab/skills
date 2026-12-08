---
title: Use NIST PQC Defaults
impact: HIGH
impactDescription: keeps key establishment on published standards
tags: crypto, pqc, ml-kem, fips
---

## Use NIST PQC Defaults

**Impact: HIGH (keeps key establishment on published standards)**

Home-grown combiners and unpublished “FIPS 206” claims leave production traffic on draft or invented primitives. Use FIPS 203 (ML-KEM), FIPS 204 (ML-DSA), and FIPS 205 (SLH-DSA). Default the KEM to **ML-KEM-768**. FN-DSA and HQC stay out of production until NIST publishes those standards. Escape hatch: CNSA/NSS systems use ML-KEM-1024 and ML-DSA-87.

**Incorrect (draft Falcon and a custom combiner):**

```typescript
const kem = createCustomCombiner('kyber-draft', 'x25519'); // invented protocol
const sig = 'FALCON-512'; // not a published FIPS 206
```

**Correct (published NIST primitives, SaaS default):**

```typescript
const pqcPolicy = {
  kem: 'ML-KEM-768',
  signature: 'ML-DSA-65',
  hashBasedFallback: 'SLH-DSA-SHA2-128s',
  combiner: 'tls-1.3-rfc10024', // protocol-defined hybrid, not a homemade mix
} as const;
```

SLH-DSA is a NIST standard and a valid hash-based fallback on general platforms. It is not a CNSA algorithm and is not approved for NSS; NSS hash-based signing uses LMS/XMSS.

Reference: [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final), [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final), [FIPS 205](https://csrc.nist.gov/pubs/fips/205/final), [NIST IR 8547](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf)
