---
title: Inventory Cryptography Before Migration
impact: HIGH
impactDescription: finds quantum-vulnerable keys before they stay in production
tags: crypto, inventory, pqc, hndl
---

## Inventory Cryptography Before Migration

**Impact: HIGH (finds quantum-vulnerable keys before they stay in production)**

Harvest-now-decrypt-later and CA-chain cutoffs cannot be prioritized without a list of algorithms, key sizes, protocols, and trust anchors. Build a cryptographic inventory covering TLS, SSH, VPN/IPsec, PKI, code signing, firmware roots, and identity tokens. Prefer the CISA term **cryptographic inventory**. A CycloneDX CBOM export is optional, not required.

**Incorrect (skip inventory, guess from one config):**

```typescript
// Assume the public API already uses hybrid TLS without reading the TLS config.
app.listen(443);
```

**Correct (record algorithms, sizes, and owners):**

```typescript
type CryptoAsset = {
  surface: 'tls' | 'ssh' | 'vpn' | 'pki' | 'code-signing' | 'firmware' | 'identity';
  algorithm: string;
  keyBitsOrSet: string;
  confidentialityYears: number;
  owner: string;
};

const inventory: CryptoAsset[] = [
  { surface: 'tls', algorithm: 'X25519', keyBitsOrSet: '256', confidentialityYears: 10, owner: 'platform' },
  { surface: 'pki', algorithm: 'ECDSA-P-256', keyBitsOrSet: '256', confidentialityYears: 5, owner: 'certs' },
];
```

Prioritize assets whose confidentiality must last past the quantum-vulnerable deprecation window. NSS inventories also flag algorithms outside CNSA 2.0/1.0; ordinary SaaS inventories record those algorithms and plan hybrid PQC rather than treating the CNSA list as an immediate rip-out order.

Reference: [CISA ACDI strategy](https://www.cisa.gov/resources-tools/resources/strategy-migrating-automated-post-quantum-cryptography-discovery-and-inventory-tools), [NSA PP-26-4956](https://www.aha.org/system/files/media/file/2026/12/national-security-agency-cybersecurity-advisory-immediate-actions-to-push-toward-post-quantum-december-2026.pdf)
