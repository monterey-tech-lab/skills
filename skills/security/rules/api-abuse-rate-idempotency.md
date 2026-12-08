---
title: Rate-Limit and Require Idempotency on Side Effects
impact: MEDIUM-HIGH
impactDescription: stops stuffing, double charges, and resource exhaustion
tags: api, rate-limit, idempotency, availability
---

## Rate-Limit and Require Idempotency on Side Effects

**Impact: MEDIUM-HIGH (stops stuffing, double charges, and resource exhaustion)**

Credential stuffing and payment retries without idempotency keys create fraud and availability failures (API4:2023 Unrestricted Resource Consumption). Apply per-IP and per-user/tenant limits at the edge or gateway, and require `Idempotency-Key` on POST charges, provisioning, and similar side effects.

Idempotency store contract, unique on `(tenantId, key)`:

- `claim(tenantId, key)` inserts an in-progress row or returns the stored `{ status, body }` when the key already completed.
- `complete(tenantId, key, { status, body })` persists the side-effect result so retries replay it.
- `release(tenantId, key)` is allowed only when the side effect never started or never committed.

**Incorrect (unlimited retries create duplicate charges):**

```typescript
app.post('/api/charges', requireAuth, async (req, res) => {
  const charge = await stripe.charges.create(req.body); // retry = second charge
  res.json(charge);
});
```

**Correct (claim the idempotency key before charging):**

```typescript
app.post('/api/charges', requireAuth, rateLimit({ perTenant: 30, windowMs: 60_000 }), async (req, res) => {
  const key = req.get('Idempotency-Key');
  if (!key) return res.status(400).json({ error: 'Idempotency-Key required' });
  // Unique (tenantId, key) claim must happen before the charge so concurrent retries cannot both pay.
  const claimed = await idempotency.claim(req.ctx.tenantId, key);
  if (claimed.existing) return res.status(claimed.existing.status).json(claimed.existing.body);
  let charged = false;
  try {
    const body = await payments.charge(req.ctx, req.body, key);
    charged = true;
    await idempotency.complete(req.ctx.tenantId, key, { status: 200, body });
    res.json(body);
  } catch (err) {
    if (!charged) await idempotency.release(req.ctx.tenantId, key);
    throw err;
  }
});
```

If `payments.charge` succeeded, keep the claim even when `complete` throws. A retry with the same `Idempotency-Key` must replay the stored result or wait; it must not charge again.

Also cap request body size and handler timeouts to blunt slowloris-style exhaustion.

Reference: [OWASP API Security Top 10](https://owasp.org/projects/api-security-project), [REST Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html)
