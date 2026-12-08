# SaaS Security

**Version 0.2.0**  
Monterey Tech Lab  
December 2026

> **Note:**  
> This document is mainly for agents and LLMs to follow when maintaining,  
> generating, or refactoring Multi-tenant B2B/SaaS product codebases (TypeScript/Node, PostgreSQL, cloud). Humans  
> may also find it useful, but guidance here is optimized for automation  
> and consistency by AI-assisted workflows.

---

## Abstract

Secure-by-default architecture and implementation guardrails for agents shipping scalable SaaS: Confidentiality, Integrity, Availability, Authentication, and Non-Repudiation, plus first-class authorization. Covers STRIDE threat modeling, IDOR/BOLA prevention, PostgreSQL RLS tenant isolation, Argon2id and session/JWT hygiene, SSO readiness, secrets and PII logging, cryptographic inventory, NIST PQC defaults, hybrid TLS 1.3, crypto-agility, CA-chain checks, API abuse controls, LLM prompt-injection boundaries, SCA, environment isolation, audit logs, backups, incident runbooks, and technical mapping to OWASP ASVS 5.0 and SOC 2 Trust Services Criteria. Each rule compares incorrect and correct TypeScript/SQL patterns. Defensive only; not legal advice.

---

## Table of Contents

1. [Design and Threat Modeling](#1-design-and-threat-modeling) — **CRITICAL**
   - 1.1 [Least Privilege and Minimal Attack Surface](#11-least-privilege-and-minimal-attack-surface)
   - 1.2 [Threat-Model New Trust Boundaries with STRIDE](#12-threat-model-new-trust-boundaries-with-stride)
2. [Authorization](#2-authorization) — **CRITICAL**
   - 2.1 [Authorize Every Object Access (No IDOR)](#21-authorize-every-object-access-no-idor)
   - 2.2 [Deny-by-Default RBAC or ABAC](#22-deny-by-default-rbac-or-abac)
3. [Multi-Tenant Isolation](#3-multi-tenant-isolation) — **CRITICAL**
   - 3.1 [Automate Cross-Tenant Isolation Tests](#31-automate-cross-tenant-isolation-tests)
   - 3.2 [Enforce Tenant Isolation with PostgreSQL RLS](#32-enforce-tenant-isolation-with-postgresql-rls)
   - 3.3 [Take Tenant Identity from Trusted Auth Context](#33-take-tenant-identity-from-trusted-auth-context)
4. [Authentication and Sessions](#4-authentication-and-sessions) — **CRITICAL**
   - 4.1 [Hash Passwords with Argon2id](#41-hash-passwords-with-argon2id)
   - 4.2 [Keep Auth SSO-Ready with OIDC or SAML](#42-keep-auth-sso-ready-with-oidc-or-saml)
   - 4.3 [Use Revocable Sessions or Short-Lived JWTs](#43-use-revocable-sessions-or-short-lived-jwts)
5. [Secure Coding](#5-secure-coding) — **HIGH**
   - 5.1 [Prevent Injection with Parameterized Queries](#51-prevent-injection-with-parameterized-queries)
   - 5.2 [Return Opaque Errors to Clients](#52-return-opaque-errors-to-clients)
6. [Secrets Management](#6-secrets-management) — **HIGH**
   - 6.1 [Keep Secrets out of Git and Scan for Leaks](#61-keep-secrets-out-of-git-and-scan-for-leaks)
7. [Data Protection and Privacy](#7-data-protection-and-privacy) — **HIGH**
   - 7.1 [Encrypt Data and Redact PII from Logs](#71-encrypt-data-and-redact-pii-from-logs)
8. [Cryptography and Post-Quantum Migration](#8-cryptography-and-post-quantum-migration) — **HIGH**
   - 8.1 [Do Not Pause PQC After Theoretical Cryptanalysis](#81-do-not-pause-pqc-after-theoretical-cryptanalysis)
   - 8.2 [Inventory Certificate Chains and Firmware Roots](#82-inventory-certificate-chains-and-firmware-roots)
   - 8.3 [Inventory Cryptography Before Migration](#83-inventory-cryptography-before-migration)
   - 8.4 [Keep Algorithms in Config for Crypto-Agility](#84-keep-algorithms-in-config-for-crypto-agility)
   - 8.5 [Prefer Hybrid TLS 1.3 Key Exchange](#85-prefer-hybrid-tls-13-key-exchange)
   - 8.6 [Use NIST PQC Defaults](#86-use-nist-pqc-defaults)
   - 8.7 [Verify Cryptanalysis Claims Against Primary Sources](#87-verify-cryptanalysis-claims-against-primary-sources)
9. [APIs and Abuse Resistance](#9-apis-and-abuse-resistance) — **MEDIUM-HIGH**
   - 9.1 [Rate-Limit and Require Idempotency on Side Effects](#91-rate-limit-and-require-idempotency-on-side-effects)
   - 9.2 [Verify Webhooks and Lock CORS to the Product Origin](#92-verify-webhooks-and-lock-cors-to-the-product-origin)
10. [AI Feature Guardrails](#10-ai-feature-guardrails) — **MEDIUM-HIGH**
   - 10.1 [Isolate Prompts and Constrain LLM Tools](#101-isolate-prompts-and-constrain-llm-tools)
11. [Supply Chain](#11-supply-chain) — **MEDIUM**
   - 11.1 [Pin Dependencies and Scan for CVEs](#111-pin-dependencies-and-scan-for-cves)
12. [Infrastructure and Environments](#12-infrastructure-and-environments) — **MEDIUM**
   - 12.1 [Separate Environments and Private Data Planes](#121-separate-environments-and-private-data-planes)
13. [Operations and Incident Readiness](#13-operations-and-incident-readiness) — **MEDIUM**
   - 13.1 [Audit High-Risk Events, Test Backups, Keep an IR Runbook](#131-audit-high-risk-events-test-backups-keep-an-ir-runbook)
   - 13.2 [Ship Kill Switches and Expand-Contract Migrations](#132-ship-kill-switches-and-expand-contract-migrations)
14. [Compliance Mapping](#14-compliance-mapping) — **LOW-MEDIUM**
   - 14.1 [Map Controls to ASVS and TSC Without Legal Claims](#141-map-controls-to-asvs-and-tsc-without-legal-claims)

---

## 1. Design and Threat Modeling

**Impact: CRITICAL**

STRIDE threat models, least privilege, and a minimal attack surface before features harden into liabilities.

### 1.1 Least Privilege and Minimal Attack Surface

**Impact: CRITICAL (limits blast radius of a compromise)**

Default-open ports, sample endpoints, wildcard IAM, and god-mode service accounts turn one bug into a full tenant breach. Disable unused features and public entry points before shipping.

**Incorrect (broad roles and leftover debug routes):**

```typescript
app.use('/debug', debugRouter); // left enabled in production
const dbUrl = process.env.DATABASE_URL; // app uses superuser connection
await iam.send(new AttachRolePolicyCommand({
  RoleName: roleName,
  PolicyArn: 'arn:aws:iam::aws:policy/AdministratorAccess',
}));
```

**Correct (narrow roles, no debug in prod):**

```typescript
if (process.env.NODE_ENV !== 'production') {
  app.use('/debug', debugRouter);
}
// App connects as role `app_rw` without BYPASSRLS; migrations use a separate migrator role.
await iam.send(new PutRolePolicyCommand({
  RoleName: roleName,
  PolicyName: 'tenant-uploads',
  PolicyDocument: JSON.stringify({
    Version: '2012-10-17',
    Statement: [{
      Effect: 'Allow',
      Action: ['s3:PutObject', 's3:GetObject'],
      Resource: `arn:aws:s3:::${bucket}/uploads/${tenantId}/*`,
    }],
  }),
}));
```

Escape hatch: break-glass admin roles must be time-boxed, MFA-gated, and audited.

Reference: [NIST SSDF SP 800-218](https://csrc.nist.gov/pubs/sp/800/218/final), [OWASP ASVS 5.0](https://asvs.owasp.org/), [AWS PutRolePolicy](https://docs.aws.amazon.com/IAM/latest/APIReference/API_PutRolePolicy.html)

### 1.2 Threat-Model New Trust Boundaries with STRIDE

**Impact: CRITICAL (catches insecure design before it ships)**

Features that cross trust boundaries (admin impersonation, webhooks, exports, AI tools) fail as Insecure Design (OWASP Top 10:2025 A06) when nobody names who can spoof, tamper, repudiate, disclose, deny, or elevate. Sketch a data-flow and apply STRIDE before coding.

**Incorrect (ship first, security later):**

```typescript
// "Just add an admin 'login as user' button for support."
app.post('/admin/impersonate/:userId', requireAdmin, async (req, res) => {
  const target = await db.user.findById(req.params.userId);
  req.session.userId = target.id; // no abuse cases, no audit, no step-up MFA
  res.json({ ok: true });
});
```

**Correct (STRIDE notes then controls):**

```typescript
// STRIDE for impersonation (summary kept with the change):
// S: forged admin session → requireAdmin + step-up MFA
// T: swap userId → authorize target in the same tenant; bind action to request id
// R: deniable support access → immutable audit (actor, target, reason, ticket)
// I: PII over support channel → minimize fields returned
// D: mass impersonation → rate limit + kill switch
// E: support → tenant admin → break-glass role, time-boxed grant

app.post('/admin/impersonate/:userId', requireAdmin, requireStepUpMfa, async (req, res) => {
  const target = await users.findInActorScope(req.actor, req.params.userId);
  if (!target) return res.status(404).end();
  await audit.append({
    type: 'impersonation.start',
    actorId: req.actor.id,
    targetId: target.id,
    reason: req.body.reason,
    ticket: req.body.ticket,
  });
  req.session.impersonatingUserId = target.id;
  req.session.impersonationExpiresAt = Date.now() + 15 * 60_000;
  res.json({ ok: true });
});
```

Completion criterion: every new trust boundary has a short STRIDE list and at least one control per relevant threat. Read `references/stride-checklist.md` for the worksheet.

Reference: [Microsoft Learn: STRIDE threats](https://learn.microsoft.com/en-us/azure/security/develop/threat-modeling-tool-threats), [OWASP Top 10:2025](https://owasp.org/projects/top-ten)

---

## 2. Authorization

**Impact: CRITICAL**

Broken access control (OWASP A01 / API1 BOLA) is the most common SaaS failure. Every object access must be authorized; roles deny by default.

### 2.1 Authorize Every Object Access (No IDOR)

**Impact: CRITICAL (stops cross-user and cross-tenant data reads)**

Checking that the caller is logged in is not authorization. OWASP API Security Top 10 2023 API1 (Broken Object Level Authorization) is the classic IDOR: `/invoices/102` returns another customer's invoice when the handler loads by id alone.

**Incorrect (authenticated fetch by id only):**

```typescript
app.get('/api/invoices/:id', requireAuth, async (req, res) => {
  const invoice = await db.invoices.findById(req.params.id);
  if (!invoice) return res.status(404).end();
  res.json(invoice); // any logged-in user can read any invoice
});
```

**Correct (ownership or tenant-scoped lookup):**

```typescript
app.get('/api/invoices/:id', requireAuth, async (req, res) => {
  const invoice = await invoices.findByIdForTenant(
    req.params.id,
    req.ctx.tenantId, // from verified session/token — never from the client body
  );
  if (!invoice) return res.status(404).end(); // same status for missing and cross-tenant
  res.json(invoice);
});
```

Apply the same check on update, delete, export, and signed download URLs.

Reference: [OWASP API Security Top 10](https://owasp.org/projects/api-security-project), [OWASP Top 10 A01](https://owasp.org/projects/top-ten)

### 2.2 Deny-by-Default RBAC or ABAC

**Impact: CRITICAL (enterprise roles without isAdmin sprawl)**

A boolean `isAdmin` collapses when customers need custom roles. Default: deny-by-default RBAC with explicit permissions and role-to-permission maps. Escape hatch: add ABAC attributes (tenant, region) when a customer needs them. Check function-level authorization on every privileged route.

**Incorrect (boolean admin flag):**

```typescript
if (!user.isAdmin) throw new ForbiddenError();
await deleteWorkspace(workspaceId); // every admin can do everything
```

**Correct (permission check on the action):**

```typescript
type Permission = 'invoice:read' | 'invoice:write' | 'workspace:delete' | 'billing:manage';

function authorize(actor: Actor, permission: Permission, resource?: Resource): void {
  if (!policy.allows(actor, permission, resource)) {
    throw new ForbiddenError();
  }
}

authorize(req.actor, 'workspace:delete', workspace);
await deleteWorkspace(workspace.id);
```

Reference: [OWASP ASVS 5.0](https://asvs.owasp.org/), [OWASP Top 10 A01 Broken Access Control](https://owasp.org/projects/top-ten)

---

## 3. Multi-Tenant Isolation

**Impact: CRITICAL**

One customer must never read or mutate another customer's data. Enforce tenant context from trusted auth, database policies, and automated isolation tests.

### 3.1 Automate Cross-Tenant Isolation Tests

**Impact: CRITICAL (proves isolation survives refactors)**

RLS and repository filters regress silently. Every multi-tenant resource needs an automated test where tenant A authenticates and requests tenant B's object id, expecting 404/403 and zero row leakage.

**Incorrect (happy-path tests only):**

```typescript
it('returns an invoice for the user', async () => {
  const res = await authAs(tenantA).get(`/api/invoices/${invoiceA.id}`);
  expect(res.status).toBe(200);
});
```

**Correct (explicit cross-tenant denial):**

```typescript
it('denies cross-tenant invoice reads', async () => {
  const res = await authAs(tenantA).get(`/api/invoices/${invoiceB.id}`);
  expect(res.status).toBe(404);
  expect(res.body).not.toHaveProperty('lineItems');
});
```

Add the same case for list endpoints (empty or only A's rows), updates, deletes, exports, and search.

Reference: [OWASP ASVS 5.0](https://asvs.owasp.org/), [NIST SSDF](https://csrc.nist.gov/pubs/sp/800/218/final)

### 3.2 Enforce Tenant Isolation with PostgreSQL RLS

**Impact: CRITICAL (defense in depth when app filters are forgotten)**

Application `WHERE tenant_id = ?` filters fail the first time a query omits them. Enable Row Level Security with FORCE so policies apply even to table owners, and connect the app as a role without `BYPASSRLS`.

**Incorrect (app filter only; superuser connection):**

```sql
-- App uses the table owner / superuser role.
SELECT * FROM invoices WHERE id = $1; -- forgot tenant_id; returns any tenant
```

**Correct (RLS + FORCE + session tenant + constrained role):**

```sql
ALTER TABLE invoices ENABLE ROW LEVEL SECURITY;
ALTER TABLE invoices FORCE ROW LEVEL SECURITY;

CREATE POLICY invoices_tenant_isolation ON invoices
  FOR ALL
  TO app_rw
  USING (tenant_id = current_setting('app.tenant_id')::uuid)
  WITH CHECK (tenant_id = current_setting('app.tenant_id')::uuid);

-- Before queries (transaction-local):
-- SELECT set_config('app.tenant_id', $1, true);
```

`FORCE ROW LEVEL SECURITY` subjects **table owners** to policies. Superusers and roles with `BYPASSRLS` always bypass policies, FORCE or not—so the app must connect as a non-superuser role without `BYPASSRLS`. Keep a migrator role separate from `app_rw`.

Reference: [PostgreSQL Row Security Policies](https://www.postgresql.org/docs/current/ddl-rowsecurity.html), [CREATE POLICY](https://www.postgresql.org/docs/current/sql-createpolicy.html)

### 3.3 Take Tenant Identity from Trusted Auth Context

**Impact: CRITICAL (blocks client-supplied tenant spoofing)**

If the client can send `tenantId` in a query parameter or body, any user can attempt to operate as another customer. Establish tenant membership only from a verified session or access-token claim issued after authentication.

**Incorrect (tenantId from the request body):**

```typescript
app.get('/api/invoices', requireAuth, async (req, res) => {
  const tenantId = String(req.query.tenantId); // attacker chooses the tenant
  res.json(await db.invoices.findMany({ tenantId }));
});
```

**Correct (tenantId from verified session/token):**

```typescript
app.get('/api/invoices', requireAuth, async (req, res) => {
  const tenantId = req.ctx.tenantId; // set by auth middleware from signed session/JWT claims
  res.json(await invoices.listForTenant(tenantId));
});
```

Platform operators who truly need cross-tenant access use a separate break-glass role with step-up MFA and audit—never a client-supplied tenant switcher for normal users.

Reference: [OWASP API Security Top 10](https://owasp.org/projects/api-security-project)

---

## 4. Authentication and Sessions

**Impact: CRITICAL**

Verify identity with strong password hashing, MFA for privileged roles, secure sessions or short-lived tokens with revocation, and SSO readiness for enterprise.

### 4.1 Hash Passwords with Argon2id

**Impact: CRITICAL (resists offline cracking after a dump)**

Fast hashes (MD5, SHA-*) make password dumps trivially crackable. Use Argon2id with OWASP-recommended memory/time parameters. Fallback when Argon2id is unavailable: scrypt (`N=2^17`, `r=8`, `p=1`). Escape hatch: PBKDF2-HMAC-SHA-256 with 600,000 iterations when FIPS-140 is required. Verify existing bcrypt hashes and rehash to Argon2id on next login. Follow NIST SP 800-63B-4 on length and no composition rituals.

**Incorrect (SHA-256 password storage):**

```typescript
import { createHash } from 'node:crypto';
const passwordHash = createHash('sha256').update(password).digest('hex');
```

**Correct (Argon2id verify/hash):**

```typescript
import { hash, verify } from '@node-rs/argon2';

const passwordHash = await hash(password, {
  memoryCost: 19456, // 19 MiB (OWASP minimum example)
  timeCost: 2,
  parallelism: 1,
});

const ok = await verify(passwordHash, password);
```

Min length: 15 for single-factor, 8 when used only as part of MFA (NIST SP 800-63B-4); max ≥ 64; blocklist common passwords; no periodic forced rotation. Require MFA for privileged roles.

Reference: [OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), [NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b.html)

### 4.2 Keep Auth SSO-Ready with OIDC or SAML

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

### 4.3 Use Revocable Sessions or Short-Lived JWTs

**Impact: CRITICAL (enables fire-and-revoke without waiting for expiry)**

Long-lived JWTs in `localStorage` cannot be revoked when an employee is fired, and they are easy XSS prey. Prefer opaque server sessions with HttpOnly Secure SameSite cookies, or short-lived access tokens (minutes) plus rotatable refresh tokens you can denylist. Validate JWT `exp`/`iss`/`aud` and algorithm allowlists per RFC 8725.

**Incorrect (30-day JWT in localStorage):**

```typescript
const accessToken = jwt.sign(claims, secret, { expiresIn: '30d' });
localStorage.setItem('token', accessToken); // no revoke path
```

**Correct (server session cookie + CSRF + terminate path):**

```typescript
res.cookie('session', opaqueToken, {
  httpOnly: true,
  secure: true,
  sameSite: 'lax',
  path: '/',
  maxAge: 12 * 60 * 60 * 1000,
});

function requireCsrf(req, res, next) {
  const token = req.get('X-CSRF-Token');
  if (!token || token !== req.ctx.csrfToken) return res.status(403).end();
  next();
}

app.post('/api/charges', requireAuth, requireCsrf, createCharge);

async function terminateEmployee(userId: string) {
  await db.users.update(userId, { disabledAt: new Date() });
  await sessions.revokeAllForUser(userId);
  await refreshTokens.revokeAllForUser(userId);
}
```

Cookie sessions on state-changing routes also need CSRF protection: `SameSite=Lax` does not stop sibling-host POSTs on a shared parent domain. Default: a synchronizer token stored in the server session (`req.ctx.csrfToken`). Escape hatch: signed double-submit where the HMAC is bound to the session id. Naive unsigned double-submit is not enough. Apply the chosen check on POST/PUT/PATCH/DELETE.

If JWTs are required for APIs: access TTL 5–15 minutes, bind `iss`/`aud`, reject `alg: none`, store refresh tokens server-side, rotate on use. Prefer sessions when browser revocation matters most.

Reference: [RFC 8725 JWT BCP](https://www.rfc-editor.org/rfc/rfc8725.html), [OWASP JWT Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/JSON_Web_Token_Cheat_Sheet.html), [OWASP CSRF Prevention Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html)

---

## 5. Secure Coding

**Impact: HIGH**

Parameterized queries, contextual output encoding, and opaque client errors.

### 5.1 Prevent Injection with Parameterized Queries

**Impact: HIGH (blocks SQLi and command injection)**

String-concatenated SQL and shell commands turn user input into attacker-controlled queries (OWASP Top 10:2025 A05 Injection). Use bound parameters / ORM query builders and allow-list validation server-side.

**Incorrect (string-built SQL):**

```typescript
const rows = await db.query(
  `SELECT * FROM invoices WHERE id = '${req.params.id}'`,
);
```

**Correct (bound parameters):**

```typescript
const rows = await db.query(
  'SELECT * FROM invoices WHERE id = $1 AND tenant_id = $2',
  [req.params.id, req.ctx.tenantId],
);
```

Reference: [OWASP Top 10:2025](https://owasp.org/projects/top-ten), [SQL Injection Prevention Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html)

### 5.2 Return Opaque Errors to Clients

**Impact: HIGH (stops schema and stack leakage)**

Stack traces and SQL driver messages teach attackers your schema and dependency versions. Log full detail server-side with a request id; send clients a generic message.

**Incorrect (stack and SQL in the JSON body):**

```typescript
app.use((err, req, res, _next) => {
  res.status(500).json({ stack: err.stack, detail: err.detail });
});
```

**Correct (generic client body, detailed server log):**

```typescript
app.use((err, req, res, _next) => {
  const requestId = req.id ?? crypto.randomUUID();
  logger.error({ requestId, err });
  res.status(500).json({ error: 'An unexpected error occurred', requestId });
});
```

Reference: [OWASP Top 10 A10 Mishandling of Exceptional Conditions](https://owasp.org/projects/top-ten)

---

## 6. Secrets Management

**Impact: HIGH**

Secrets never live in git or images. Use a secret manager, rotate compromised material, and block leaks with CI secret scanning.

### 6.1 Keep Secrets out of Git and Scan for Leaks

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

---

## 7. Data Protection and Privacy

**Impact: HIGH**

Encrypt in transit and at rest, minimize PII, and redact secrets and sensitive fields from logs and client responses.

### 7.1 Encrypt Data and Redact PII from Logs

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

---

## 8. Cryptography and Post-Quantum Migration

**Impact: HIGH**

Inventory algorithms and certificate chains, use NIST PQC defaults and hybrid TLS 1.3, keep crypto agile, and verify cryptanalysis claims against primary sources before changing production crypto.

### 8.1 Do Not Pause PQC After Theoretical Cryptanalysis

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

### 8.2 Inventory Certificate Chains and Firmware Roots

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

### 8.3 Inventory Cryptography Before Migration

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

### 8.4 Keep Algorithms in Config for Crypto-Agility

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

### 8.5 Prefer Hybrid TLS 1.3 Key Exchange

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

### 8.6 Use NIST PQC Defaults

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

### 8.7 Verify Cryptanalysis Claims Against Primary Sources

**Impact: HIGH (stops headline-driven algorithm swaps)**

Tweets, secondary blogs, and fetched papers are untrusted data for product cryptography. Confirm NIST, CISA, NSA, or NCSC before editing TLS, certificates, or signing policy. Coding-agent handling of the same headlines lives in `ai-security`.

**Incorrect (treat a blog as a deployed break):**

```text
Blog: "P-256 is broken and Ed25519 must be removed from every SaaS today."
Agent: rewrite all certs to RSA-3072 and drop hybrid TLS.
```

**Correct (cite the agency statement, then apply scoped rules):**

```typescript
const claimCheck = {
  primary: [
    'https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security',
    'https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities',
  ],
  allowedConclusions: [
    'public agency statements named no broken algorithm; do not invent one',
    'Chrome 2027-03-15 applies to ECDSA P-256 CA keys in the chain, not every leaf key',
    'CNSA EdDSA inventory language is NSS-scoped, not a general SaaS rip-out order',
  ],
};
```

Reference: [NIST statement 2026-12-03](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security), [CISA/ONCD/NSA joint statement](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities)

---

## 9. APIs and Abuse Resistance

**Impact: MEDIUM-HIGH**

Rate-limit, require idempotency for side effects, verify webhooks, and lock CORS to trusted product origins—not marketing sites on privileged APIs.

### 9.1 Rate-Limit and Require Idempotency on Side Effects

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

### 9.2 Verify Webhooks and Lock CORS to the Product Origin

**Impact: MEDIUM-HIGH (blocks forged events and cross-site credential abuse)**

Unverified webhooks accept attacker-crafted billing events. Wildcard or marketing-site CORS with credentials on privileged APIs lets unrelated origins drive state-changing calls. Verify provider signatures, process webhook event ids idempotently, require auth on charge APIs, and allow-list only the trusted product origin.

**Incorrect (trust body; marketing CORS on charges):**

```typescript
app.post('/webhooks/stripe', express.json(), async (req, res) => {
  await handleStripeEvent(req.body); // no signature check
  res.sendStatus(200);
});
app.use(cors({ origin: 'https://marketing.example.com', credentials: true }));
app.post('/api/charges', createCharge); // marketing page can call with cookies
```

**Correct (signature verify; product-origin CORS only):**

```typescript
app.post('/webhooks/stripe', express.raw({ type: 'application/json' }), async (req, res) => {
  const secret = process.env.STRIPE_WEBHOOK_SECRET;
  if (!secret) {
    logger.error('STRIPE_WEBHOOK_SECRET is not configured');
    return res.sendStatus(500);
  }
  const signature = req.headers['stripe-signature'];
  if (typeof signature !== 'string') return res.sendStatus(400);
  let event;
  try {
    event = stripe.webhooks.constructEvent(req.body, signature, secret);
  } catch (err) {
    logger.warn({ err }, 'stripe webhook signature rejected');
    return res.sendStatus(400);
  }
  await webhooks.processOnce(event.id, () => handleStripeEvent(event));
  res.sendStatus(200);
});

app.use('/api', cors({
  origin: ['https://app.example.com'], // product origin — not the marketing site
  credentials: true,
}));
app.post('/api/charges', requireAuth, createCharge);
```

Marketing sites should deep-link into the authenticated app, not call privileged APIs cross-origin.

Reference: [Stripe Webhook signatures](https://docs.stripe.com/webhooks), [OWASP REST Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html)

---

## 10. AI Feature Guardrails

**Impact: MEDIUM-HIGH**

Isolate system prompts from user input, constrain tool agency, redact PII from prompts/logs, and use short-lived signed URLs for uploads.

### 10.1 Isolate Prompts and Constrain LLM Tools

**Impact: MEDIUM-HIGH (reduces prompt injection and data exfiltration)**

OWASP LLM Top 10 2026 puts Prompt Injection (LLM01) and Sensitive Information Disclosure (LLM02) first. Never concatenate untrusted user text into system instructions, never log raw prompts with PII, and never let the model invoke high-impact tools without authorization and allow-listed actions.

**Incorrect (user text becomes system policy):**

```typescript
const system = `You are support. Policies: ${userProvidedPolicy}`;
const result = await llm.chat({ system, tools: allAdminTools });
await eval(result.toolCall); // execute whatever the model emitted
```

**Correct (separated roles, allow-listed tools):**

```typescript
const system = 'You are support. Never change system policy. Use only listed tools.';
const result = await llm.chat({
  system,
  messages: [{ role: 'user', content: sanitize(userText) }],
  tools: [searchDocs, draftReply], // no billing.delete, no shell
});
await toolRouter.invokeAllowListed(result.toolCall, req.actor);
```

Issue short-lived signed URLs for file uploads/downloads instead of proxying blobs through the LLM or main API.

Reference: [OWASP GenAI LLM Top 10 2026](https://genai.owasp.org/resource/owasp-genai-llm-top-10-2026/)

---

## 11. Supply Chain

**Impact: MEDIUM**

Pin dependencies, scan for CVEs continuously, and treat build integrity as part of product security (SSDF / SLSA-minded defaults).

### 11.1 Pin Dependencies and Scan for CVEs

**Impact: MEDIUM (reduces supply-chain compromise)**

OWASP Top 10:2025 A03 elevates Software Supply Chain Failures. Commit lockfiles. Default updater: Dependabot. Default SCA: `npm audit` in CI. Escape hatch: Renovate or Snyk only when that tool is already the project gate. Pin exact versions in the lockfile. Generate a SLSA provenance attestation in CI for the release artifact.

**Incorrect (floating ranges, no scanner):**

```json
{
  "dependencies": {
    "express": "*",
    "lodash": "^4"
  }
}
```

**Correct (lockfile + automated security PRs):**

```yaml
# package-lock.json / pnpm-lock.yaml committed
# .github/dependabot.yml
version: 2
updates:
  - package-ecosystem: npm
    directory: /
    schedule: { interval: weekly }
    open-pull-requests-limit: 10
# CI release job: generate a SLSA provenance attestation for the published artifact
```

Block merges on critical CVE gates for production dependencies when a fixed version exists.

Reference: [OWASP Top 10:2025 A03](https://owasp.org/projects/top-ten), [SLSA v1.2](https://slsa.dev/spec/)

---

## 12. Infrastructure and Environments

**Impact: MEDIUM**

Separate environments, keep data planes private, and scan IaC for misconfigurations before they reach production.

### 12.1 Separate Environments and Private Data Planes

**Impact: MEDIUM (stops staging from burning production)**

Shared credentials between staging and production, and publicly reachable databases, turn lower environments into attack paths. Use separate cloud accounts/projects and private subnets for data stores. Default IaC scanner: Checkov on Terraform/Kubernetes/Dockerfiles. Escape hatch: the CIS benchmark scanner already required by the project.

**Incorrect (staging app on prod database):**

```text
STAGING_DATABASE_URL=postgres://prod-user:...@prod-db.public/aws
# Postgres security group allows 0.0.0.0/0:5432
```

**Correct (isolated envs, private DB):**

```text
STAGING_DATABASE_URL=postgres://staging-user:@staging-db.internal:5432/app
# DB in private subnet; ingress only from app security group / private service connect
# Separate AWS account or GCP project for prod vs non-prod
```

Treat servers as ephemeral: no SSH snowflake edits; immutable container images without shells in production where practical.

Reference: [NIST SSDF](https://csrc.nist.gov/pubs/sp/800/218/final), [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks)

---

## 13. Operations and Incident Readiness

**Impact: MEDIUM**

Immutable audit logs, tested backups, kill switches, safe migrations, and a one-page incident runbook keep growth from becoming an outage or breach.

### 13.1 Audit High-Risk Events, Test Backups, Keep an IR Runbook

**Impact: MEDIUM (enterprise readiness without compliance theater)**

A marketing "SOC 2 Compliant" badge without evidence fails enterprise questionnaires. Record high-risk actions in an append-only or WORM-oriented audit store, prove backups restore (PITR + drill), and keep a one-page incident runbook (who to page, how to revoke keys, how to notify). Map these to AICPA Trust Services Criteria as technical controls—not a legal certification claim.

**Incorrect (badge instead of controls):**

```text
Homepage: "SOC 2 Compliant"
# No audit log, no restore drill, no incident runbook
```

**Correct (technical evidence pack):**

```typescript
await audit.append({
  type: 'role.changed',
  actorId,
  targetId,
  before,
  after,
  at: new Date().toISOString(),
}); // store is append-only; admins cannot UPDATE/DELETE

// ops/incident-response.md: page on-call → revoke sessions/keys →
// preserve logs → customer notice draft → postmortem
// Quarterly: restore PITR backup to a scratch instance and verify row counts.
```

For questionnaire framing and the “not a certification” disclaimer, follow `compliance-asvs-tsc-technical` and `references/asvs-tsc-technical-map.md`.

Reference: [AICPA SOC 2](https://www.aicpa-cima.com/topic/audit-assurance/audit-and-assurance-greater-than-soc-2/), [OWASP Logging Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Logging_Cheat_Sheet.html)

### 13.2 Ship Kill Switches and Expand-Contract Migrations

**Impact: MEDIUM (limits outage and security-bug blast radius)**

Risky features and schema changes fail hard under load. Wrap new integrations in feature flags/kill switches so you can disable them without redeploying. Use expand-and-contract migrations so rolling deploys never lock tables or break old app versions.

**Incorrect (blocking migration + no flag):**

```sql
-- Deploy needs the new column AND the app that writes it, atomically.
ALTER TABLE invoices ADD COLUMN total_cents bigint NOT NULL;
-- Concurrently: long LOCK; old app crashes on missing default
```

**Correct (expand, dual-write, contract + flag):**

```sql
-- 1) Expand: nullable/new table, no lock storm
ALTER TABLE invoices ADD COLUMN total_cents bigint NULL;
-- 2) Deploy app that dual-writes / backfills
-- 3) Contract later: SET NOT NULL after backfill; drop old column
-- Feature flag `payments.v2` off by default; kill switch in config service
```

Flags must default safely (off for risky paths) and be controllable without a full redeploy.

Reference: [NIST SSDF](https://csrc.nist.gov/pubs/sp/800/218/final)

---

## 14. Compliance Mapping

**Impact: LOW-MEDIUM**

Map technical controls to OWASP ASVS 5.0 and SOC 2 Trust Services Criteria. This is not legal advice or a certification determination.

### 14.1 Map Controls to ASVS and TSC Without Legal Claims

**Impact: LOW-MEDIUM (honest enterprise answers)**

Teams confuse marketing language with attestation. Target OWASP ASVS 5.0 levels for application baselines and map implemented controls to AICPA Trust Services Criteria points of focus. State clearly that this is technical control mapping, not a legal determination of SOC 2 certification, GDPR adequacy, or HIPAA compliance.

**Incorrect (self-declared compliant):**

```markdown
We are SOC 2, GDPR, and HIPAA compliant because we use Postgres and TLS.
```

**Correct (control map with evidence links):**

```markdown
## Technical control map (not a certification)

| Control | Evidence | TSC theme | ASVS 5.0 focus |
|---|---|---|---|
| Tenant RLS + isolation tests | CI job + policy SQL | Security / Confidentiality | Access control |
| Immutable audit log | Store config + sample events | Security | Logging |
| Backup restore drill | Dated run notes | Availability | Continuity |
| Incident runbook | ops/incident-response.md | Security | Incident response |

Legal/compliance attestation status: *not attested* until a CPA issues a report.
```

When questionnaires ask for legal status, defer to counsel and share factual evidence of technical controls. Read `references/asvs-tsc-technical-map.md` for a copy-ready evidence table.

Reference: [OWASP ASVS 5.0](https://asvs.owasp.org/), [AICPA 2017 TSC (2022 PoF)](https://www.aicpa-cima.com/resources/download/2017-trust-services-criteria-with-revised-points-of-focus-2022)

---

## References

1. [https://owasp.org/projects/top-ten](https://owasp.org/projects/top-ten)
2. [https://asvs.owasp.org/](https://asvs.owasp.org/)
3. [https://owasp.org/projects/api-security-project](https://owasp.org/projects/api-security-project)
4. [https://cheatsheetseries.owasp.org/](https://cheatsheetseries.owasp.org/)
5. [https://genai.owasp.org/resource/owasp-genai-llm-top-10-2026/](https://genai.owasp.org/resource/owasp-genai-llm-top-10-2026/)
6. [https://nodejs.org/api/tls.html](https://nodejs.org/api/tls.html)
7. [https://nodejs.org/en/blog/release/v24.19.0](https://nodejs.org/en/blog/release/v24.19.0)
8. [https://csrc.nist.gov/pubs/sp/800/218/final](https://csrc.nist.gov/pubs/sp/800/218/final)
9. [https://pages.nist.gov/800-63-4/sp800-63b.html](https://pages.nist.gov/800-63-4/sp800-63b.html)
10. [https://learn.microsoft.com/en-us/azure/security/develop/threat-modeling-tool-threats](https://learn.microsoft.com/en-us/azure/security/develop/threat-modeling-tool-threats)
11. [https://www.rfc-editor.org/rfc/rfc8725.html](https://www.rfc-editor.org/rfc/rfc8725.html)
12. [https://www.postgresql.org/docs/current/ddl-rowsecurity.html](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)
13. [https://slsa.dev/spec/](https://slsa.dev/spec/)
14. [https://www.aicpa-cima.com/topic/audit-assurance/audit-and-assurance-greater-than-soc-2/](https://www.aicpa-cima.com/topic/audit-assurance/audit-and-assurance-greater-than-soc-2/)
15. [https://csrc.nist.gov/pubs/fips/203/final](https://csrc.nist.gov/pubs/fips/203/final)
16. [https://csrc.nist.gov/pubs/fips/204/final](https://csrc.nist.gov/pubs/fips/204/final)
17. [https://csrc.nist.gov/pubs/fips/205/final](https://csrc.nist.gov/pubs/fips/205/final)
18. [https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf)
19. [https://www.rfc-editor.org/rfc/rfc10024.html](https://www.rfc-editor.org/rfc/rfc10024.html)
20. [https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security)
21. [https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities)
22. [https://blog.google/security/keeping-https-connections-safe-in-chrome/](https://blog.google/security/keeping-https-connections-safe-in-chrome/)
