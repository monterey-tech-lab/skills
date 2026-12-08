---
title: Keep Auth SSO-Ready with OIDC or SAML
impact: HIGH
impactDescription: avoids rewriting auth for enterprise deals
tags: authn, sso, oidc, saml
---

## Keep Auth SSO-Ready with OIDC or SAML

**Impact: HIGH (avoids rewriting auth for enterprise deals)**

Enterprise buyers require SAML/OIDC SSO. Homegrown email/password-only auth forces a rewrite under sales pressure. Default: a hosted OIDC IdP that can add SAML later, without changing the session/authorization model. Escape hatch: a SAML-only IdP when a customer contract requires it.

**Incorrect (password-only forever):**

```typescript
// Custom users table + bcrypt only. SSO deferred "until we need it."
app.post('/login', passwordLoginHandler);
```

**Correct (OIDC callback checks state, PKCE, and nonce):**

```typescript
// Browser completes OIDC against the IdP; app stores a local session mapped to tenant membership.
app.get('/auth/callback', async (req, res) => {
  const pending = await oidc.readPending(req); // code_verifier + expected state/nonce, set at /auth/start
  if (!pending || req.query.state !== pending.state) {
    return res.status(400).end();
  }
  const profile = await oidc.exchange({
    code: req.query.code,
    codeVerifier: pending.codeVerifier, // PKCE for all client types (OWASP OAuth 2.0 / RFC 9700)
    redirectUri: pending.redirectUri,
  });
  if (profile.nonce !== pending.nonce) return res.status(400).end();
  const user = await users.linkFederatedIdentity(profile);
  await sessions.create(res, user);
  res.redirect('/app');
});
```

MFA for privileged roles remains required even when SSO is enabled; prefer enforcing MFA at the IdP when possible.

Reference: [OWASP Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), [OWASP OAuth 2.0 Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/OAuth2_Cheat_Sheet.html)
