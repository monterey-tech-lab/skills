---
title: Encrypt Data and Redact PII from Logs
impact: HIGH
impactDescription: limits breach blast radius and observability leaks
tags: data, tls, encryption, pii, privacy
---

## Encrypt Data and Redact PII from Logs

**Impact: HIGH (limits breach blast radius and observability leaks)**

Cleartext traffic and verbose logs turn routine incidents into reportable breaches. Enforce TLS for all external and service traffic, encrypt sensitive stores/backups at rest with cloud KMS-managed keys, minimize collected PII, and scrub passwords, tokens, and payment fields before logs leave the process.

**Incorrect (HTTP and raw body logging):**

```typescript
logger.info({ body: req.body }); // passwords, PANs, tokens
// API served over http://api.example.com
```

**Correct (TLS bind or HTTPS redirect + allow-listed structured logs):**

```typescript
import { createServer } from 'node:https';
import { readFileSync } from 'node:fs';

createServer(
  { key: readFileSync(process.env.TLS_KEY_PATH), cert: readFileSync(process.env.TLS_CERT_PATH) },
  app,
).listen(443);

app.use((req, res, next) => {
  if (!req.secure && req.get('x-forwarded-proto') !== 'https') {
    return res.redirect(301, `https://${req.hostname}${req.originalUrl}`);
  }
  next();
});
app.use(helmet.hsts({ maxAge: 31536000, includeSubDomains: true }));

app.use((req, _res, next) => {
  logger.info({
    requestId: req.id,
    route: req.path,
    userId: req.ctx?.userId,
    // never: password, authorization, cookie, cardNumber, ssn
  });
  next();
});
```

HSTS is defense-in-depth after HTTPS exists. It does not terminate TLS.

Prefer payment provider elements so PANs never hit your servers. Keys live in KMS/HSM, not in application config files.

Reference: [OWASP Transport Layer Protection](https://cheatsheetseries.owasp.org/cheatsheets/Transport_Layer_Protection_Cheat_Sheet.html), [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)
