---
title: Keep Algorithms in Config for Crypto-Agility
impact: HIGH
impactDescription: lets operators swap primitives without a rewrite
tags: crypto, agility, config, pqc
---

## Keep Algorithms in Config for Crypto-Agility

**Impact: HIGH (lets operators swap primitives without a rewrite)**

Hard-coded algorithm names force an emergency code change when a primitive is deprecated. Put KEM, signature, TLS group, and certificate-key choices in config or policy, and keep at least one approved fallback family the platform already supports.

**Incorrect (algorithm names baked into handlers):**

```typescript
await ml_kem_768.encapsulate(peerKey);
await ml_dsa_65.sign(payload);
```

**Correct (policy object loaded at boot):**

```typescript
type CryptoPolicy = {
  kem: 'ML-KEM-768' | 'ML-KEM-1024';
  signature: 'ML-DSA-65' | 'ML-DSA-87' | 'SLH-DSA-SHA2-128s';
  tlsGroups: string;
};

const policy: CryptoPolicy = loadCryptoPolicy(); // file or secret-manager config
const firstGroup = policy.tlsGroups.split(':')[0];
assert(firstGroup === 'X25519MLKEM768' || firstGroup === 'SecP384r1MLKEM1024');
// SaaS default is X25519MLKEM768 first. CNSA/NSS may start with SecP384r1MLKEM1024.
```

NSS fallback hash-based signatures are LMS or XMSS (SP 800-208), not SLH-DSA. General SaaS may keep SLH-DSA as the hash-based fallback.

Reference: [NIST IR 8547](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf), [NCSC statement on PQC research](https://www.ncsc.gov.uk/news/ncsc-statement-on-recent-post-quantum-cryptography-research), [CNSA 2.0 FAQ](https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0__FAQ_v2.2.PDF)
