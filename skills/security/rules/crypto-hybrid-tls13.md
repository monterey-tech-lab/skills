---
title: Prefer Hybrid TLS 1.3 Key Exchange
impact: HIGH
impactDescription: protects TLS secrets against harvest-now-decrypt-later
tags: crypto, tls, hybrid, ml-kem
---

## Prefer Hybrid TLS 1.3 Key Exchange

**Impact: HIGH (protects TLS secrets against harvest-now-decrypt-later)**

Classical-only TLS 1.3 key exchange (X25519, P-256, RSA) leaves recorded handshakes open once a cryptographically relevant quantum computer exists. Enable TLS 1.3 and the RFC 10024 hybrid groups first. Default to `X25519MLKEM768`. A classical fallback such as `X25519` is allowed after the hybrid names so older clients can still connect. Do not pin the list to classical-only groups. Escape hatch: CNSA/NSS uses `SecP384r1MLKEM1024` or other NSA-approved hybrids, not a homemade combiner.

**Incorrect (classical-only groups on a public API):**

```typescript
import { createServer } from 'node:https';

createServer({
  key: process.env.TLS_KEY,
  cert: process.env.TLS_CERT,
  minVersion: 'TLSv1.2',
  ecdhCurve: 'P-256',
}, app);
```

**Correct (TLS 1.3 with RFC 10024 hybrid first):**

```typescript
import { createServer } from 'node:https';

createServer({
  key: process.env.TLS_KEY,
  cert: process.env.TLS_CERT,
  minVersion: 'TLSv1.3',
  ecdhCurve: 'X25519MLKEM768:SecP256r1MLKEM768:X25519',
}, app);
```

Requires a runtime with OpenSSL 3.5+ TLS groups. After deploy, confirm the negotiated group with `node <skill-dir>/scripts/check-tls-group.mjs --host=<api-host> --require-hybrid` using `scripts/check-tls-group.mjs` from the installed skill directory. The helper verifies the certificate (`-verify_return_error`) and fails closed on a bad hostname or untrusted CA. Node 22 `getEphemeralKeyInfo()` returns `{}` for hybrid groups even when `X25519MLKEM768` was negotiated; Node 24.19.0+ / 26.5.0+ can report `{ type: 'TLSGroup', name }`. An empty Node 22 object is not proof that hybrid TLS failed. Pre-standard Kyber draft groups are obsolete.

Reference: [RFC 10024](https://www.rfc-editor.org/rfc/rfc10024.html), [Node.js TLS `ecdhCurve`](https://nodejs.org/api/tls.html), [NIST IR 8547](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf)
