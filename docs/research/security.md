# Research: security

Date: 2026-12-04 (refresh) · Original: 2026-11-15 · Purpose: Secure-by-default architecture and implementation guardrails for agents shipping multi-tenant B2B/SaaS (MVP → SOC 2 technical readiness), now including post-quantum migration defaults · Recommendation: **extend security**

## Changes since 2026-11-15

Refresh focused on **post-quantum cryptography (PQC) migration** and **December 2026 AI-assisted cryptanalysis claims**. Prior OWASP/ASVS/auth/RLS findings below still hold unless noted.

**Decision update:** original recommendation was **build** (skill now exists at `skills/security` v0.1.0). Refresh recommendation is **extend security** — keep SaaS AppSec rules; add the originally planned but unshipped `crypto-` section for approved algorithms, hybrid TLS, cryptographic inventory, crypto-agility, and claim verification. Do not create a new skill. `ai-security` owns only the coding-agent / headline-as-untrusted-data slice.

**What changed in the evidence base:**
- NIST FIPS 203/204/205 remain the published PQC standards. NIST IR 8547 (final October 2026) is the transition roadmap. NIST’s 2026-12-03 statement remains confident in FIPS 203–205 and says a *future* more aggressive deprecation timeline will be published; that revised timeline is **not** yet issued.
- Federal policy now includes EO 14412 (2026-06-22) and OMB M-26-15 (2026-06-24). M-26-15 does not apply to national security systems.
- Anthropic published four Lean-formalized lattice papers on 2026-11-30. CIRG, NIST, and UK NCSC state the results are theoretical and not a practical break of deployed ML-KEM or ML-DSA.
- ONCD, NSA, and CISA issued a 2026-12-02 joint statement that SI companies disclosed discoveries affecting **some cryptography currently in use**, with no immediate widespread threat. Algorithm names were not published. Treat this as a separate track from Anthropic’s lattice papers.
- NSA PP-26-4956 (December 2026) tells NSS owners/operators/vendors to inventory cryptography, move TLS to 1.3 with PQC, and follow RFC 10024 for hybrids. CNSA 2.0 remains NSS-specific (ML-KEM-1024, ML-DSA-87). CNSA 2.0 FAQ v2.2: SLH-DSA is not CNSA and is not approved for NSS.
- Chrome Root Program (2026-12-03): from 2027-03-15, Chrome will distrust TLS chains that include ECDSA P-256 **CA** keys. Leaf/server P-256 keys are not blocked by that change.
- External PQC skills exist as migration playbooks or offensive attack labs. Monterey’s gap is SaaS ship defaults with incorrect/correct examples and evals.
- Node.js 22 `tlsSocket.getEphemeralKeyInfo()` documents only `DH` and `ECDH` and returns `{}` for hybrid ML-KEM groups. Node 24.19.0 and 26.5.0 added `{ type: 'TLSGroup', name }` ([24.19.0 notes](https://nodejs.org/en/blog/release/v24.19.0), [PR 64119](https://github.com/nodejs/node/pull/64119)). Local check 2026-12-04: Node 22.23.4 + OpenSSL 3.5.9 negotiated `X25519MLKEM768` while `getEphemeralKeyInfo()` returned `{}`; `openssl s_client` printed `Negotiated TLS1.3 group: X25519MLKEM768`. Classical X25519 printed `Peer Temp Key: X25519, 253 bits`. Unverified `openssl s_client` still prints a group after a self-signed or hostname-mismatch handshake, so the skill helper requires `-verify_return_error` and verify code 0.
- OWASP Top 10 for LLM Applications 2026 (resource 2026-08-03 / repo 2026-08-04) keeps LLM01 Prompt Injection and LLM02 Sensitive Information Disclosure.
- Review follow-up 2026-12-06: OWASP OAuth 2.0 Cheat Sheet requires Authorization Code + PKCE for all client types, `state`/nonce CSRF protection, and PKCE to stop stolen-code redemption ([OAuth2 Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/OAuth2_Cheat_Sheet.html), accessed 2026-12-06). Cookie-authenticated state changes still need a CSRF token; SameSite alone is not the full defense. OWASP recommends the synchronizer token for stateful apps and signed, session-bound HMAC double-submit as the safer double-submit variant; naive unsigned double-submit is discouraged ([CSRF Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html), accessed 2026-12-06). AWS inline role policies use `PutRolePolicy` with `RoleName`, `PolicyName`, and `PolicyDocument` ([IAM PutRolePolicy](https://docs.aws.amazon.com/IAM/latest/APIReference/API_PutRolePolicy.html)). gitleaks latest GitHub release is v8.30.1, published 2026-03-21 ([releases/latest](https://github.com/gitleaks/gitleaks/releases/latest), accessed 2026-12-06). The TLS helper must fail closed when `openssl s_client` exits non-zero, even if a group line appears in the transcript. An idempotency claim must stay in place after a successful charge; releasing it because `complete` threw would let a retry charge again. HSTS does not terminate TLS; the Correct data-path example must bind HTTPS or redirect HTTP to HTTPS.

**Still true from 2026-11-15:** novel/home-grown crypto remains out of scope; `data-encrypt-and-redact-pii` still only requires TLS, not algorithm agility; IDOR/RLS/JWT/webhook findings unchanged.

## 1. Question / proposed scope

**Proposed skill name:** `security`

**Question:** Should monterey-tech-lab/skills publish a new **rule-based** Agent Skill that teaches agents building or reviewing scalable SaaS / startup products to apply secure-by-default architecture and implementation guardrails—Confidentiality, Integrity, Availability, Authentication, and Non-Repudiation—across design, code, auth, data, multi-tenancy, APIs, supply chain, testing, and deployment?

**Audience:** Engineers and agents shipping multi-tenant B2B/SaaS (MVP through enterprise / SOC 2 *technical* readiness).

**Stack default:** Language-agnostic principles; primary incorrect/correct examples in TypeScript/Node, PostgreSQL, and cloud (AWS/GCP patterns). Complements existing `swift` (does not duplicate Keychain / notarization / Apple-platform security).

**In scope (agreed branches):**
1. Design / threat modeling (STRIDE, least privilege, attack-surface cut)
2. Secure coding (validation, SQLi/XSS, secrets, safe errors)
3. Auth & sessions (MFA, hashing, cookies, short JWTs, SSO readiness)
4. Data protection & crypto (TLS, at-rest, key management, PII/logs)
5. Multi-tenant SaaS (tenant isolation, IDOR, RBAC/ABAC)
6. APIs & abuse (rate limits, idempotency, webhooks, CORS)
7. Supply chain, testing, IaC, ops readiness (SCA/SAST/DAST, backups, IR runbook)

**Content pillars:** Five CIA+ properties (Confidentiality, Integrity, Availability, Authentication, Non-Repudiation); phase checklists (threat modeling, least privilege, OWASP secure coding, auth/sessions, crypto, SCA, SAST/DAST, IaC, ASVS / SOC 2 technical baselines); ~26 startup SaaS guardrails (RLS, IDOR, RBAC/SSO, rate limit, idempotency, webhooks, CORS, VPC/secrets/env separation, PII in logs, prompt injection, signed URLs, secret scanning, Dependabot, audit logs, kill switches, expand-contract migrations, IR runbook).

**Out of scope:** Writing exploits / offensive payloads; novel crypto design; legal advice on GDPR/HIPAA/PCI (technical control mapping only); deep Apple-platform security (owned by `swift`); pure network/SOC tooling unrelated to the product codebase; copying third-party skill bodies verbatim.

**Skill type planned:** rule-based (catalogue of independent guardrails with Incorrect/Correct examples), matching `swift` authoring patterns.

**Repo overlap today:** Published product skills are `swift` (Swift/SwiftUI/macOS) and `craft-and-taste` (UI/UX craft). Neither is an AppSec / SaaS security skill.

---

## 2. Prior art

| Skill | Repo / listing | Installs (skills.sh, accessed 2026-11-15) | Covers | Misses (vs proposed `security`) | License |
|---|---|---|---|---|---|
| OWASP Secure Agent Playbook (19 skills: `code-review-security`, `api-security-review`, `web-security-review`, `sca-audit`, `iac-security-review`, `secrets-scan`, AI/agent audits, etc.) | [owasp/secure-agent-playbook](https://github.com/OWASP/secure-agent-playbook) · [skills.sh](https://www.skills.sh/owasp/secure-agent-playbook) | ~5.7K total across skills; top skills ~852 / 667 / 505 installs | Procedure-oriented **security review plays** grounded in OWASP Top 10, API Top 10, ASVS data, SCA/IaC/secrets; strong agent *audit* workflows | Not a build-default catalogue for **startup multi-tenant SaaS product agents**; thin on Postgres RLS / tenant isolation as ship defaults; review-first rather than incorrect/correct implementation rules in monterey style | **CC-BY-4.0** ([LICENSE](https://owasp.github.io/secure-agent-playbook/LICENSE.md)); ASVS/Top 10 etc. often **CC BY-SA 4.0** (see THIRD_PARTY_NOTICES) — attribute if adapting; prefer primary sources |
| `owasp-security` | [agamm/claude-code-owasp](https://github.com/agamm/claude-code-owasp) · [skills.sh](https://www.skills.sh/agamm/claude-code-owasp/owasp-security) | ~2.7K | Review workflow + large reference set (Top 10:2025, ASVS 5.0, LLM/Agentic, multi-language pitfalls, config/supply chain) | Generic Top 10 review kit; not SaaS multi-tenant / SOC 2 technical velocity guardrails; not monterey rule-based product skill | **MIT** |
| `sota-code-security` (+ related `sota-threat-modeling`, `sota-identity-access`, `sota-secrets-management`, `sota-security-compliance`) | [martinholovsky/sota-skills](https://github.com/martinholovsky/sota-skills) · [skills.sh](https://www.skills.sh/martinholovsky/sota-skills/sota-code-security) | Repo ~251 total; `sota-code-security` ~10 | BUILD + AUDIT modes; OWASP Top 10 2025 / API 2023 / LLM+Agentic; CWE-mapped rules | Broad SOTA kit, not focused on multi-tenant B2B SaaS ship defaults; CC-BY adaptation needs attribution; not in this repo’s quality/eval harness | **CC-BY-4.0** |
| `owasp-security-check` | [sergiodxa/agent-skills](https://github.com/sergiodxa/agent-skills) · [skills.sh](https://www.skills.sh/sergiodxa/agent-skills/owasp-security-check) | Listing does not show large install count; GitHub ~92 stars | ~20 rules / 5 categories; TS incorrect/correct for access control, auth, etc. | Narrower than full SaaS lifecycle; no RLS/tenant/SSO/IR/SOC 2 mapping depth | **MIT** |
| `code-security` | [semgrep/agent-skills](https://github.com/semgrep/agent-skills) · [skills.sh](https://www.skills.sh/semgrep/agent-skills/code-security) | Not prominently ranked on skills.sh home for this query | Multi-language secure coding rules (crypto, JWT, CSRF, SSRF, …) with incorrect/correct examples | Coupled to Semgrep ecosystem; license restricts naive reuse; not SaaS multi-tenant product architecture | **Semgrep Rules License v1.0** — do **not** copy rule text; treat as structural prior art only |
| `security` (hub + sub-skills) | [tyler-r-kendrick/agent-skills](https://github.com/tyler-r-kendrick/agent-skills) | Not a top skills.sh hit for this query | Encyclopedia hub: OWASP, threat modeling, auth, crypto, API, supply chain, AI security, SDLC | Too broad / navigation-oriented; includes pentest/red-team branches we explicitly out-of-scope; not startup SaaS defaults with Postgres examples | **MIT** |
| `security-secure-coding` (+ auth/authz/threat-modeling siblings) | [KentoShimizu/sw-agent-skills](https://github.com/kentoshimizu/sw-agent-skills) · [skills.sh](https://www.skills.sh/kentoshimizu/sw-agent-skills/security-secure-coding) | Low single-digit installs on listing | Secure-coding workflow + checklist assets; sibling skills for auth/authz/secrets/threat modeling | Fragmented workflows; little multi-tenant SaaS / RLS / SOC 2 technical mapping | **Apache-2.0** |
| Other GitHub SKILL.md hits (`harness-auth`, polymath `discover-security`, etc.) | Various | Niche | Specialized auth audits or skill routers | Not a published monterey product skill; uneven quality | Check per-repo before any adaptation |
| `performing-post-quantum-cryptography-migration` | [plurigrid/asi](https://github.com/plurigrid/asi) · [skills.sh](https://www.skills.sh/plurigrid/asi/performing-post-quantum-cryptography-migration) | Listing does not show a large install count; GitHub page showed 0 stars on 2026-12-04 | Inventory, hybrid TLS (`X25519MLKEM768`), crypto-agility, ML-KEM/ML-DSA validation, IR 8547 timeline, OpenSSL/oqs-provider commands | Procedure/tooling playbook, not monterey incorrect/correct SaaS defaults; cites IR 8547 IPD rather than the October 2026 final; does not cover December 2026 claim verification or Chrome P-256 CA cutoff | **Apache-2.0** (SKILL.md frontmatter) — summarize only |
| `migrating-to-post-quantum-cryptography` | [mukul975/Anthropic-Cybersecurity-Skills](https://github.com/mukul975/Anthropic-Cybersecurity-Skills) · [skills.sh](https://www.skills.sh/mukul975/anthropic-cybersecurity-skills/migrating-to-post-quantum-cryptography) | Catalog-scale repo; per-skill installs not prominent | Defensive HNDL/CBOM/hybrid TLS playbook mapped to ATT&CK/CSF | Cyber range / ATT&CK framing; not monterey eval-gated SaaS rules | **Apache-2.0** |
| `algorithm-selection` | [RedHatProductSecurity/prodsec-skills](https://github.com/RedHatProductSecurity/prodsec-skills) · [skills.sh](https://www.skills.sh/redhatproductsecurity/prodsec-skills/algorithm-selection) | Not a top skills.sh install leader for this query | Banned/deprecated/recommended algorithms; hybrid TLS groups; config-over-code agility | Still lists ECDSA P-256 as the signature default and “continue P-256 until HSM ML-DSA”; Chrome 2027-03-15 CA-chain cutoff and December 2026 inventory/claim checks are missing | Repo **Apache-2.0**; skill frontmatter also cites **CC BY 4.0** / CoSAI CodeGuard — cite, do not paste |
| `pqc-implementation-attack`, `post-quantum-migration-attack`, `quantum-crypto-attack` | [brucesongs/kali-claw](https://www.skills.sh/brucesongs/kali-claw/pqc-implementation-attack) | Offense-oriented listings | Side-channel, downgrade, combiner, and QKD attack labs | **Out of scope** for this defensive skill; do not adapt attack procedures | Check repo LICENSE; do not paste |

**PQC prior-art note (2026-12-04):** Summarize only. Do not copy offensive PQC skills. Red Hat and plurigrid may inform structure (hybrid group names, inventory-then-agility order) with attribution; monterey text stays original and cites NIST/IETF/NSA/CISA/Chrome.

**Hard boundary:** Summarize only. Do **not** paste skill bodies into monterey content. Prefer official OWASP/NIST/IETF/PostgreSQL/SLSA/AICPA sources. MIT/Apache-2.0/CC-BY may inform *structure* with attribution; Semgrep Rules License content must not be copied. OWASP ASVS/Top 10 materials are typically CC BY-SA 4.0—cite and do not republish substantial verbatim requirement text.

---

## 3. Current facts (with sources)

Accessed **2026-11-15** unless noted.

### Standards & baselines
- **OWASP ASVS stable version is 5.0.0** (released 30 May 2025 at Global AppSec EU). Prefer versioned requirement IDs such as `v5.0.0-…`. ([asvs.owasp.org](https://asvs.owasp.org/), [asvs.owasp.org/news](https://asvs.owasp.org/news/), [OWASP/ASVS](https://github.com/OWASP/ASVS))
- **OWASP Top 10:2025** is the current Top 10. Categories include A01 Broken Access Control, A02 Security Misconfiguration, A03 Software Supply Chain Failures, A04 Cryptographic Failures, A05 Injection, A06 Insecure Design, A07 Authentication Failures, A08 Software or Data Integrity Failures, A09 Security Logging & Alerting Failures, A10 Mishandling of Exceptional Conditions. SSRF rolled into A01; supply chain expanded from “vulnerable components.” ([owasp.org/projects/top-ten](https://owasp.org/projects/top-ten), [OWASP/Top10 2025 intro](https://github.com/OWASP/Top10/blob/master/2025/docs/en/0x00_2025-Introduction.md))
- **OWASP API Security Top 10 2023** remains the API-specific Top 10 (BOLA/IDOR as API1, broken auth, resource consumption, SSRF, etc.). ([owasp.org/projects/api-security-project](https://owasp.org/projects/api-security-project))
- **OWASP Cheat Sheet Series** is the practical implementation companion (AuthN, Password Storage, Session Management, JWT, REST, TLS, Secrets, etc.); project license **CC BY-SA 4.0**. ([Cheat Sheet Series project](https://owasp.org/www-project-cheat-sheets/), [cheatsheetseries.owasp.org](https://cheatsheetseries.owasp.org/))
- **NIST SSDF final is SP 800-218 Version 1.1** (Feb 2022). **SP 800-218 Rev. 1 / SSDF 1.2** exists as an **initial public draft** (17 Dec 2025)—cite as draft until finalized. ([SP 800-218](https://csrc.nist.gov/pubs/sp/800/218/final), [SSDF publications](https://csrc.nist.gov/projects/ssdf/publications), [SP 800-218r1 IPD](https://csrc.nist.gov/pubs/sp/800/218/r1/ipd))
- **NIST SP 800-63B-4** (Digital Identity Guidelines — Authentication) is the current password/authenticator baseline cited by OWASP AuthN/Password Storage sheets: min length 15 for single-factor passwords (8 when used only as part of MFA); no composition rules; no periodic rotation; blocklist checks; max length ≥ 64. ([nvlpubs NIST.SP.800-63B-4](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-63B-4.pdf), [pages.nist.gov/800-63-4](https://pages.nist.gov/800-63-4/sp800-63b.html))
- **SLSA specification current approved version is 1.2** (Build track L0–L3 + Source track). Older v1.0/v1.1 pages are marked retired. ([slsa.dev/spec](https://slsa.dev/spec/), [Build levels overview](https://slsa.dev/spec/v1.1/levels) historical; use v1.2 index)
- **SOC 2** examinations use AICPA **2017 Trust Services Criteria** (Security, Availability, Processing Integrity, Confidentiality, Privacy) **with Revised Points of Focus — 2022**. Skill should map *technical* controls only, not give legal/compliance advice. ([AICPA TSC download](https://www.aicpa-cima.com/resources/download/2017-trust-services-criteria-with-revised-points-of-focus-2022), [SOC 2 topic](https://www.aicpa-cima.com/topic/audit-assurance/audit-and-assurance-greater-than-soc-2/))

### Threat modeling & pillars
- **STRIDE** maps Spoofing→Authentication, Tampering→Integrity, Repudiation→Non-repudiation, Information Disclosure→Confidentiality, Denial of Service→Availability, Elevation of Privilege→Authorization. Microsoft SDL still documents STRIDE for threat modeling. ([Microsoft Learn — Threat Modeling Tool threats](https://learn.microsoft.com/en-us/azure/security/develop/threat-modeling-tool-threats), [SDL Secure by Design / STRIDE](https://www.microsoft.com/en-us/securityengineering/sdl/practices/secure-by-design), [MSDN STRIDE article (archive)](https://learn.microsoft.com/en-us/archive/msdn-magazine/2006/november/uncover-security-design-flaws-using-the-stride-approach))
- The five proposed skill pillars (Confidentiality, Integrity, Availability, Authentication, Non-Repudiation) align with STRIDE’s property mapping; **Authorization / least privilege** should still appear as an explicit rule section even if not named as a sixth pillar (Elevation of Privilege / Broken Access Control).

### Auth, sessions, JWT
- Prefer modern password hashing: **Argon2id** first (e.g. m=19 MiB, t=2, p=1 among OWASP minima). If Argon2id is unavailable, OWASP names scrypt (`N=2^17`, `r=8`, `p=1`) as the fallback; bcrypt is legacy-only; PBKDF2-HMAC-SHA-256 at 600,000 iterations is the FIPS-140 hatch. Never fast hashes alone for passwords. ([Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), accessed 2026-12-06)
- AuthN defaults: MFA where practical; generic error messages; throttling/lockout careful of DoS; re-auth for sensitive actions; OIDC for SSO; avoid security questions. ([Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html))
- **JWT BCP: RFC 8725 / BCP 225** — algorithm allowlists; do not trust header `alg` alone; validate cryptographic ops; sufficient key entropy; reject misuse of `none` unless explicitly intended and otherwise protected. ([RFC 8725](https://www.rfc-editor.org/rfc/rfc8725.html))
- OWASP JWT Cheat Sheet: prefer server sessions when revocation is required; validate `exp`/`nbf`/`iss`/`aud`; don’t put secrets in claims; denylist/`jti` if using JWTs as sessions. ([JSON Web Token Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/JSON_Web_Token_Cheat_Sheet.html), [REST Security Cheat Sheet — JWT](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html))

### Multi-tenant data (PostgreSQL)
- **Row Level Security:** `ALTER TABLE … ENABLE ROW LEVEL SECURITY` + `CREATE POLICY`; default-deny when enabled with no policy; owners/superusers/`BYPASSRLS` bypass unless `FORCE ROW LEVEL SECURITY`; use `USING` + `WITH CHECK`; beware covert channels via RI constraints. ([PostgreSQL 18 docs — Row Security Policies](https://www.postgresql.org/docs/current/ddl-rowsecurity.html), [CREATE POLICY](https://www.postgresql.org/docs/current/sql-createpolicy.html))

### APIs & AI-adjacent product risks
- API1:2023 Broken Object Level Authorization is the classic **IDOR** class agents routinely miss on `/resource/:id` handlers. ([API Security Top 10](https://owasp.org/projects/api-security-project))
- **OWASP Top 10 for LLM Applications 2025** (CC BY-SA 4.0) — Prompt Injection (LLM01), Sensitive Information Disclosure (LLM02), Improper Output Handling, Unbounded Consumption, etc.—grounds PII-in-prompts / prompt-injection guardrails for SaaS AI features. ([genai.owasp.org LLM Top 10](https://genai.owasp.org/llm-top-10/), [OWASP project page](https://owasp.org/projects/top-10-for-large-language-model-applications))

### Post-quantum standards, migration, and December 2026 claims (accessed 2026-12-04)

- **FIPS 203 (ML-KEM)**, **FIPS 204 (ML-DSA)**, and **FIPS 205 (SLH-DSA)** were published **2024-08-13**. ML-KEM parameter sets: 512 / 768 / 1024. ([FIPS 203](https://csrc.nist.gov/pubs/fips/203/final), [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final), [FIPS 205](https://csrc.nist.gov/pubs/fips/205/final))
- **FN-DSA (Falcon)** is selected and planned for **FIPS 206**, still in development as of late 2026; no final FIPS 206. **HQC** was selected 2025-03-11 as an alternative KEM; the HQC FIPS is under development and is approved only after publication. ([NIST PQC standardization](https://csrc.nist.gov/Projects/Post-Quantum-Cryptography/Post-Quantum-Cryptography-Standardization), [IR 8547 PDF](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf))
- **NIST IR 8547** *Transition to Post-Quantum Cryptography Standards* is **final** (CSRC landing page; PDF dated October 2026). It deprecates quantum-vulnerable public-key cryptography after **2030** and disallows it after **2035**. NIST recommends **ML-KEM-768** as the default parameter set. Hybrid key-establishment is permitted as a hedge; NIST notes hybrids add complexity and are typically temporary. Symmetric primitives with ≥128-bit classical strength remain Category 1 or better. ([IR 8547 CSRC](https://csrc.nist.gov/pubs/ir/8547/final), [PDF](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf))
- **EO 14412** (2026-06-22) and **OMB M-26-15** (2026-06-24): federal HVA / high-impact systems adopt PQC for key establishment by **2030-12-31** and digital signatures by **2031-12-31**. M-26-15 requires migration plans, crypto-agility, and TLS 1.3 support no later than 2030-01-02 for covered agencies. **M-26-15 does not apply to NSS.** ([EO 14412 PDF](https://www.whitehouse.gov/wp-content/uploads/2026/06/eo-14412.pdf), [M-26-15 PDF](https://www.whitehouse.gov/wp-content/uploads/2026/06/M-26-15-Execution-of-the-Migration-to-Post-Quantum-Cryptography.pdf), [CSRC M-26-15](https://csrc.nist.gov/Topics/Laws-and-Regulations/executive-documents/OMB-M-26-15))
- **CISA cryptographic inventory:** agencies should use automated discovery/inventory of CRQC-vulnerable algorithms, services, and key lengths. CISA’s 2024 strategy uses “cryptographic inventory,” not “CBOM,” as the official term. ([CISA ACDI strategy](https://www.cisa.gov/resources-tools/resources/strategy-migrating-automated-post-quantum-cryptography-discovery-and-inventory-tools), [PDF](https://www.cisa.gov/sites/default/files/2024-09/Strategy-for-Migrating-to-Automated-PQC-Discovery-and-Inventory-Tools.pdf))
- **RFC 10024** (Standards Track, 2026) specifies TLS 1.3 PQ/T hybrids: `X25519MLKEM768` (recommended), `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`. Pre-standard Kyber draft groups are obsoleted. ([RFC 10024](https://www.rfc-editor.org/rfc/rfc10024.html), [RFC 9794](https://www.rfc-editor.org/rfc/rfc9794.html), [RFC 9954](https://www.rfc-editor.org/rfc/rfc9954.html))
- **NSA CNSA 2.0** (portal + 2025 algorithms advisory + FAQ v2.2, October 2026): NSS public-key PQC is **ML-KEM-1024** and **ML-DSA-87**; firmware/software signing may also use LMS/XMSS (SP 800-208). AES-256 and SHA-384/512. **SLH-DSA is not part of CNSA and is not approved for any NSS use.** FAQ: NSA does not require hybrids for NSS; only NSA-identified hybrids count as CNSA 2.0 compliant. ([CNSA portal](https://www.nsa.gov/resources/cnsa-suite/), [CNSA 2.0 algorithms PDF](https://media.defense.gov/2025/May/30/2003728741/-1/-1/0/CSA_CNSA_2.0_ALGORITHMS.PDF), [FAQ v2.2](https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0__FAQ_v2.2.PDF))
- **NSA PP-26-4956** *Immediate Actions to Push Toward Post-Quantum* (December 2026): inventory TLS/IPsec/SSH/PKI/code signing/Wi-Fi/identity; flag algorithms not in CNSA 2.0 or 1.0 (e.g. DSA, curves other than P-384/P-521 for ECDH/ECDSA, EdDSA, deprecated DH groups, pairing-based crypto); TLS 1.3 with PQC where available; hybrid per RFC 10024; interim CNSA 1.0 (RSA-3072 / P-384) where products cannot yet do PQC; PQC CAs/roots; procurement of updatable firmware roots. This inventory list is **CNSA/NSS-oriented**, not a general-SaaS order to rip out Ed25519 immediately. ([advisory PDF via AHA mirror of PP-26-4956](https://www.aha.org/system/files/media/file/2026/12/national-security-agency-cybersecurity-advisory-immediate-actions-to-push-toward-post-quantum-december-2026.pdf), [NSA press release 2026-12-02](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/))
- **ONCD / NSA / CISA joint statement (2026-12-02):** frontier SI models solved hard mathematics problems; companies disclosed discoveries that **impact the security of some cryptography currently in use**; current assessment is **no immediate and widespread threat**; upgrade digital infrastructure. The statement names no algorithm. ([CISA](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities), [White House PDF](https://www.whitehouse.gov/wp-content/uploads/2026/12/Encryption-Statement.pdf))
- **NIST statement (2026-12-03):** assessed Anthropic’s research; remains confident in NIST PQC standards; organizations should accelerate PQC, prioritizing high-risk systems; NIST will **soon** release a revised, more aggressive deprecation timeline. No new dates were published. ([NIST statement](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security))
- **Anthropic lattice papers (2026-11-30):** four papers + Lean 4 formalization in `anthropics/formal-math`. Main paper: galactic quasi-polynomial **quantum** algorithms; “not practical for the parameter sets of ML-KEM and ML-DSA.” ([paper 1 PDF](https://raw.githubusercontent.com/anthropics/formal-math/main/lattices/papers/01-quasi-polynomial-quantum-algorithms.pdf), [lattices README](https://github.com/anthropics/formal-math/blob/main/lattices/README.md))
- **CIRG initial assessment (2026-11-30):** attack cost on ML-KEM/ML-DSA is galactic and requires large-scale quantum computation; continue PQC transition; prefer highest feasible security level; hybrids across math families; agile replacement. ([CIRG statement 1](https://cirg.org/statements/1/))
- **UK NCSC (2026-12-01):** Anthropic’s work is not a threat to deployed ML-KEM/ML-DSA; continue migration; crypto-agility. **2026-12-02:** high-value/critical systems should follow NCSC timelines, highest-priority actions by 2031-01-01. ([NCSC 2026-12-01](https://www.ncsc.gov.uk/news/ncsc-statement-on-recent-post-quantum-cryptography-research), [NCSC 2026-12-02](https://www.ncsc.gov.uk/news/ncsc-advises-urgent-action-on-migration-to-post-quantum-cryptography))
- **Industry joint statement (2026-12-02):** Amazon, Anthropic, Apple, Cloudflare, Google, Meta, Microsoft, OpenAI, and Oracle support moving to NIST PQC algorithms as soon as possible. ([Anthropic mirror](https://www.anthropic.com/news/joint-statement-post-quantum-cryptography))
- **Chrome Root Program (2026-12-03):** from **2027-03-15 00:00 UTC**, Chrome intends to stop trusting TLS server certs whose chain includes an ECDSA P-256 CA key. Subscriber/leaf P-256 keys are not affected by that change. Chrome encourages hybrid `X25519MLKEM768`. ([Chrome Security blog](https://blog.google/security/keeping-https-connections-safe-in-chrome/), [CCADB notice](https://groups.google.com/a/ccadb.org/g/public/c/E4M_IG6VT_o))
- **Practitioner analyses** (IBM, Cloudflare, Cisco, Tenable, GitGuardian) agree: Anthropic’s result is theoretical; do not pause PQC; inventory and agility matter. Use as secondary confirmation only. ([IBM](https://research.ibm.com/blog/anthropic-pqc-security), [Cloudflare](https://blog.cloudflare.com/pq-is-still-safe/), [Cisco](https://blogs.cisco.com/security/ai-just-stress-tested-post-quantum-cryptography-dont-pause-accelerate), [Tenable](https://www.tenable.com/blog/anthropics-lattice-cryptography-papers-what-they-mean-for-post-quantum-security), [GitGuardian](https://blog.gitguardian.com/post-quantum-cryptography-anthropic-nsa/))

**Do not encode as fact:** “P-256 is broken”; “Ed25519 must be removed from all SaaS now”; “RSA-3072 is the only stopgap for every product.” Chrome’s rule is CA-chain P-256. NSA’s EdDSA/DSA inventory language is CNSA-scoped. RSA-3072 / P-384 is CNSA 1.0 interim for systems that cannot yet run PQC.

### Claim audit of the user-supplied knowledge module (2026-12-04)

| Claim | Status | Primary source |
|---|---|---|
| FIPS 203/204/205, Aug 2024 | VERIFIED | [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) |
| FN-DSA and HQC selected backups | PARTIALLY VERIFIED — selected, **not yet published FIPS** | [NIST PQC standardization](https://csrc.nist.gov/Projects/Post-Quantum-Cryptography/Post-Quantum-Cryptography-Standardization) |
| IR 8547 Oct 2026; deprecate after 2030; disallow after 2035 | VERIFIED | [IR 8547](https://csrc.nist.gov/pubs/ir/8547/final) |
| EO 14412 and M-26-15 dates | VERIFIED; M-26-15 excludes NSS | [M-26-15](https://www.whitehouse.gov/wp-content/uploads/2026/06/M-26-15-Execution-of-the-Migration-to-Post-Quantum-Cryptography.pdf) |
| Joint ONCD/NSA/CISA statement 2026-12-02 | VERIFIED | [CISA](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities) |
| NIST 2026-12-03 statement | VERIFIED; revised timeline **not yet published** | [NIST](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security) |
| Nine-company industry statement | VERIFIED | [Anthropic](https://www.anthropic.com/news/joint-statement-post-quantum-cryptography) |
| Anthropic four Lean papers | VERIFIED | [formal-math paper 1](https://raw.githubusercontent.com/anthropics/formal-math/main/lattices/papers/01-quasi-polynomial-quantum-algorithms.pdf) |
| No immediate break of deployed ML-KEM/ML-DSA | VERIFIED (NIST, CIRG, NCSC). SLH-DSA was not the subject of the lattice attack. | [NIST](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security) |
| Hybrid X25519 + ML-KEM-768 | VERIFIED as `X25519MLKEM768` in RFC 10024 | [RFC 10024](https://www.rfc-editor.org/rfc/rfc10024.html) |
| NSA immediately phases out EdDSA/Ed25519 for all systems | PARTIALLY VERIFIED — inventory/flag for **CNSA** profiles; not a published proof that Ed25519 is broken | [PP-26-4956](https://www.aha.org/system/files/media/file/2026/12/national-security-agency-cybersecurity-advisory-immediate-actions-to-push-toward-post-quantum-december-2026.pdf) |
| SLH-DSA as CNSA backup | FALSE for NSS — SLH-DSA is NIST-approved but not CNSA | [CNSA FAQ v2.2](https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0__FAQ_v2.2.PDF) |

---

## 4. Common agent mistakes this skill must prevent

1. **Missing object-/tenant-level authorization (IDOR / BOLA)** — treat “user is logged in” as enough; fetch by client-supplied ID without tenant check. Evidence: OWASP Top 10 A01; API1:2023; observed baseline agent behavior on CRUD APIs.
2. **Relying on app-layer filters alone for multi-tenancy** — omit Postgres RLS / `FORCE ROW LEVEL SECURITY` for shared tables; service roles bypass policies silently. Evidence: [PostgreSQL RLS docs](https://www.postgresql.org/docs/current/ddl-rowsecurity.html).
3. **Unsafe JWT defaults** — `alg: none`, trusting header algorithm, long-lived access tokens in `localStorage`, no `aud`/`iss`/`exp` validation, JWT-as-session without revocation. Evidence: [RFC 8725](https://www.rfc-editor.org/rfc/rfc8725.html), [OWASP JWT Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/JSON_Web_Token_Cheat_Sheet.html).
4. **Weak or outdated password storage** — SHA-*/MD5, unsalted hashes, bcrypt without understanding 72-byte limit, composition-rule policies that fight NIST 800-63B-4. Evidence: [Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), [SP 800-63B-4](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-63B-4.pdf).
5. **Secrets and PII leakage** — API keys in git/env committed to images; PII or tokens in logs/errors/traces; verbose exception payloads to clients. Evidence: Top 10 A02/A04/A09; Cheat Sheet Series Error Handling / Logging guidance.
6. **Skipping threat modeling / insecure design** — ship features without trust boundaries, least privilege, or abuse cases (webhooks, admin impersonation, export endpoints). Evidence: Top 10 A06; Microsoft STRIDE/SDL.
7. **Supply chain & integrity gaps** — no lockfile SCA, unsigned artifacts, mutable tags in CI, no SBOM/provenance path toward SLSA L1+. Evidence: Top 10 A03/A08; [SLSA v1.2](https://slsa.dev/spec/).
8. **API abuse blindness** — no rate limits, missing idempotency keys on payments/side effects, webhook receivers without signature verify + replay protection, permissive CORS `*`. Evidence: API4/API2/API8; OWASP REST/Webhook patterns.
9. **LLM feature shortcuts** — concatenate untrusted user content into system prompts; log full prompts with PII; grant tools excessive agency. Evidence: [OWASP LLM Top 10 2026](https://genai.owasp.org/resource/owasp-genai-llm-top-10-2026/).
10. **Compliance theater without technical controls** — claiming “SOC 2 ready” without audit logs, access reviews, change management, backups/restore tests, or incident runbooks. Evidence: [AICPA TSC](https://www.aicpa-cima.com/resources/download/2017-trust-services-criteria-with-revised-points-of-focus-2022) (map controls; no legal advice).
11. **Treating cryptanalysis headlines as a deployed break** — pausing PQC, ripping out ML-KEM, or staying on RSA/P-256-only TLS after Anthropic’s lattice papers. Evidence: [NIST 2026-12-03](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security), [CIRG](https://cirg.org/statements/1/), [NCSC 2026-12-01](https://www.ncsc.gov.uk/news/ncsc-statement-on-recent-post-quantum-cryptography-research).
12. **Skipping cryptographic inventory** — cannot prioritize HNDL or Chrome CA-chain work without algorithms, key sizes, and trust chains. Evidence: [NSA PP-26-4956](https://www.aha.org/system/files/media/file/2026/12/national-security-agency-cybersecurity-advisory-immediate-actions-to-push-toward-post-quantum-december-2026.pdf), [CISA ACDI](https://www.cisa.gov/sites/default/files/2024-09/Strategy-for-Migrating-to-Automated-PQC-Discovery-and-Inventory-Tools.pdf).
13. **Classical-only TLS key exchange** — RSA/ECDH/X25519 without ML-KEM leaves harvest-now-decrypt-later exposure. Evidence: [IR 8547](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf), [RFC 10024](https://www.rfc-editor.org/rfc/rfc10024.html).
14. **Applying CNSA 2.0 as the SaaS default** — ML-KEM-1024 / ML-DSA-87 / no SLH-DSA is NSS policy, not the general NIST default (ML-KEM-768). Evidence: [CNSA FAQ v2.2](https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0__FAQ_v2.2.PDF), [IR 8547](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf).
15. **Hard-coded algorithms and unpublished “FIPS 206/HQC” claims** — cannot swap primitives; vendor “FIPS 206 support” before publication is draft/Falcon, not a NIST standard. Evidence: [IR 8547](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf).
16. **Claiming a public SI statement broke a named algorithm** — the joint statement is public and names no algorithm. Evidence: [CISA joint statement](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities).
17. **Ignoring CA-chain algorithm changes** — leaf P-256 can still fail in Chrome after 2027-03-15 if any CA in the chain is P-256. Evidence: [Chrome Security blog](https://blog.google/security/keeping-https-connections-safe-in-chrome/).

---

## 5. Gaps this skill would fill

### vs external prior art
| Gap | Why monterey `security` should own it |
|---|---|
| **Build-default SaaS product skill** (not only review plays) | OWASP playbook / agamm excel at *audit procedures*; agents shipping MVPs need incorrect/correct **implementation** defaults |
| **Multi-tenant B2B focus** (tenant ID in session, RLS, IDOR, RBAC/ABAC, SSO readiness) | Sparse or generic in most skills.sh entries |
| **Startup velocity + enterprise readiness** | Secret scanning, Dependabot/SCA, expand-contract migrations, kill switches, IR runbook, audit logs framed for SOC 2 *technical* TSC mapping |
| **Primary stack examples** | TypeScript/Node + PostgreSQL + AWS/GCP patterns; not 20-language encyclopedias |
| **Repo quality bar** | Evals, triggers, research file, `npm run check` — third-party skills are not in this harness |
| **Five pillars + Authorization as first-class** | Explicit CIA + Authentication + Non-Repudiation framing agents can recite; prior art usually Top-10-ordered only |

### vs this repository
| Existing skill | Overlap | Boundary |
|---|---|---|
| `swift` | Secrets-in-Keychain, webhook signature verify, auth token refresh, xcconfig no secrets, notarization | Keep Apple-platform / SwiftUI rules in `swift`. `security` may *point* to client→API auth themes but must not duplicate Keychain/notarization/macOS distribution |
| `craft-and-taste` | None material | UI craft only; no AppSec |
| `ai-security` | Crypto headlines ingested by coding agents; untrusted web text | `security` owns product crypto/PQC defaults. `ai-security` owns assistant hygiene and “verify primary sources before changing crypto from a tweet,” then cross-links here. |

### PQC gaps vs prior art (2026-12-04)
| Gap | Why monterey `security` should own it |
|---|---|
| SaaS hybrid TLS + NIST defaults, not OpenSSL scanner recipes | Prior PQC skills are inventory scripts or attack labs |
| CNSA as an escape hatch, not the default | CNSA 2.0 is NSS-specific |
| Claim verification without inventing named-algorithm breaks | December 2026 headlines mixed two tracks |
| Chrome 2027-03-15 CA-chain inventory | Shipped `security` has TLS but no certificate-chain algorithm check |

**Do not extend `swift` or `craft-and-taste`** for this topic: wrong trigger surface and audience.

---

## 6. Recommendation

**extend `security`** (the skill already exists). Original 2026-11-15 decision was **build**.

Justification: (1) Shipped `security` has no `crypto-` rules even though the original brief listed approved-algorithm defaults. (2) External PQC skills are migration scanners or offensive labs; they do not provide monterey incorrect/correct SaaS rules plus evals. (3) A new skill would split TLS/PQC away from the SaaS trigger surface. Encode only verified NIST/IETF/NSA/CISA/Chrome facts; do not invent named-algorithm breaks from public statements that name none.

---

## 7. Proposed scope & suggested rule section map

**Candidate skill type:** rule-based (why: independent guardrails with Incorrect/Correct code, impact tags, and section prefixes—same as `swift`; progressive disclosure via `references/` for STRIDE checklist, ASVS Level mapping, SOC 2 TSC technical map).

### Suggested `rules/_sections.md` map

| Priority | Section ID / prefix | Impact | Maps to pillars / branches |
|---|---|---|---|
| 1 | `design-` | CRITICAL | Threat modeling (STRIDE), least privilege, attack-surface cut, insecure design (A06) |
| 2 | `authz-` | CRITICAL | Broken access control, IDOR/BOLA, RBAC/ABAC, deny-by-default |
| 3 | `tenant-` | CRITICAL | Multi-tenant isolation, Postgres RLS, cross-tenant tests |
| 4 | `authn-` | CRITICAL | Passwords (Argon2id), MFA, sessions/cookies, short JWTs, SSO/OIDC readiness |
| 5 | `coding-` | HIGH | Input validation, injection (SQLi/XSS/command), safe errors, SSRF |
| 6 | `secrets-` | HIGH | No secrets in repo/images; vault/SM; rotation; CI secret scanning |
| 7 | `data-` | HIGH | TLS in transit, encryption at rest, KMS, PII minimization, logging hygiene |
| 8 | `crypto-` | HIGH | Approved algorithms only; no novel crypto; key management |
| 9 | `api-` | MEDIUM-HIGH | Rate limits, idempotency keys, webhook verify+idempotency, CORS allowlists |
| 10 | `ai-` | MEDIUM-HIGH | Prompt injection, PII in prompts/logs, tool least privilege, signed URLs for downloads |
| 11 | `supply-` | MEDIUM | SCA/Dependabot, lockfiles, SLSA-minded provenance, SBOM |
| 12 | `test-` | MEDIUM | SAST/DAST in CI, authz regression tests, tenant isolation tests |
| 13 | `iac-` | MEDIUM | Env separation, VPC/private data planes, least-privilege IAM, IaC scanning |
| 14 | `ops-` | MEDIUM | Audit logs, backups/restore drills, kill switches, expand-contract migrations, IR runbook |
| 15 | `compliance-` | LOW-MEDIUM | ASVS level targeting, SOC 2 TSC *technical* control map (non-legal) |

### Seed rule themes (~26 startup guardrails → first rules)
- Tenant: session carries `tenantId`; every query scoped; RLS + FORCE; cross-tenant integration test
- Authz: authorize every object access; no IDOR; admin vs member function-level checks
- Authn: Argon2id; MFA for privileged roles; HttpOnly Secure SameSite cookies; access JWT ≤15–60m + refresh rotation; OIDC ready
- API: rate limit per tenant/IP; Idempotency-Key on side effects; verify webhook signatures; CORS explicit origins
- Data/AI: no PII in logs; redacted errors; prompt injection boundaries; time-limited signed URLs
- Velocity: secret scanning; Dependabot/SCA gate; audit log for authz/admin; feature kill switch; expand-contract migrations; IR runbook template

**Out of scope (reaffirm):** exploit PoCs; custom crypto; legal opinions; Apple Keychain/notarization; SIEM product cookbooks.

### Refresh scope for crypto / PQC (2026-12-04)

Add shipped `crypto-` rules (HIGH): cryptographic inventory; NIST FIPS 203/204/205 defaults (ML-KEM-768); TLS 1.3 + RFC 10024 hybrid; crypto-agility; do not pause PQC after theoretical lattice papers; verify primary sources; CA-chain / firmware-root procurement. CNSA 2.0 is an escape hatch for NSS. Do not ship FN-DSA or HQC as current standards.

---

## 8. Sources

### Prior art / catalogs
- [owasp/secure-agent-playbook](https://github.com/OWASP/secure-agent-playbook) · [skills.sh listing](https://www.skills.sh/owasp/secure-agent-playbook) · [CC-BY-4.0 LICENSE](https://owasp.github.io/secure-agent-playbook/LICENSE.md) — accessed 2026-11-15
- [agamm/claude-code-owasp `owasp-security`](https://www.skills.sh/agamm/claude-code-owasp/owasp-security) · MIT LICENSE — accessed 2026-11-15
- [martinholovsky/sota-skills `sota-code-security`](https://www.skills.sh/martinholovsky/sota-skills/sota-code-security) · CC-BY-4.0 — accessed 2026-11-15
- [sergiodxa/agent-skills `owasp-security-check`](https://www.skills.sh/sergiodxa/agent-skills/owasp-security-check) · MIT — accessed 2026-11-15
- [semgrep/agent-skills `code-security`](https://www.skills.sh/semgrep/agent-skills/code-security) · Semgrep Rules License v1.0 — accessed 2026-11-15
- [tyler-r-kendrick/agent-skills `security`](https://github.com/tyler-r-kendrick/agent-skills/blob/main/skills/security/SKILL.md) · MIT — accessed 2026-11-15
- [KentoShimizu/sw-agent-skills](https://github.com/kentoshimizu/sw-agent-skills) · Apache-2.0 — accessed 2026-11-15

### Primary / official
- [OWASP ASVS](https://asvs.owasp.org/) · [News (5.0.0)](https://asvs.owasp.org/news/) · [OWASP/ASVS](https://github.com/OWASP/ASVS) — accessed 2026-11-15
- [OWASP Top 10](https://owasp.org/projects/top-ten) · [Top10:2025 Introduction](https://github.com/OWASP/Top10/blob/master/2025/docs/en/0x00_2025-Introduction.md) — accessed 2026-11-15
- [OWASP API Security Top 10](https://owasp.org/projects/api-security-project) — accessed 2026-11-15
- [OWASP Cheat Sheet Series](https://owasp.org/www-project-cheat-sheets/) · [Authentication](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html) · [Password Storage](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html) · [JWT](https://cheatsheetseries.owasp.org/cheatsheets/JSON_Web_Token_Cheat_Sheet.html) · [REST Security](https://cheatsheetseries.owasp.org/cheatsheets/REST_Security_Cheat_Sheet.html) — accessed 2026-11-15
- [OWASP Top 10 for LLM Applications](https://owasp.org/projects/top-10-for-large-language-model-applications) · [genai.owasp.org LLM Top 10](https://genai.owasp.org/llm-top-10/) — accessed 2026-11-15
- [NIST SP 800-218 SSDF v1.1](https://csrc.nist.gov/pubs/sp/800/218/final) · [SSDF publications](https://csrc.nist.gov/projects/ssdf/publications) · [SP 800-218r1 IPD](https://csrc.nist.gov/pubs/sp/800/218/r1/ipd) — accessed 2026-11-15
- [NIST SP 800-63B-4 PDF](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-63B-4.pdf) · [HTML](https://pages.nist.gov/800-63-4/sp800-63b.html) — accessed 2026-11-15
- [Microsoft STRIDE / Threat Modeling Tool](https://learn.microsoft.com/en-us/azure/security/develop/threat-modeling-tool-threats) · [SDL threat modeling](https://www.microsoft.com/en-us/securityengineering/sdl/threatmodeling) · [Secure by Design](https://www.microsoft.com/en-us/securityengineering/sdl/practices/secure-by-design) — accessed 2026-11-15
- [RFC 8725 JWT BCP](https://www.rfc-editor.org/rfc/rfc8725.html) — accessed 2026-11-15
- [PostgreSQL Row Security Policies](https://www.postgresql.org/docs/current/ddl-rowsecurity.html) · [CREATE POLICY](https://www.postgresql.org/docs/current/sql-createpolicy.html) — accessed 2026-11-15
- [SLSA specification (v1.2)](https://slsa.dev/spec/) — accessed 2026-11-15
- [AICPA 2017 TSC (2022 PoF)](https://www.aicpa-cima.com/resources/download/2017-trust-services-criteria-with-revised-points-of-focus-2022) · [SOC 2 overview](https://www.aicpa-cima.com/topic/audit-assurance/audit-and-assurance-greater-than-soc-2/) — accessed 2026-11-15

### Repo context
- Local `skills/swift`, `skills/craft-and-taste`, `docs/research/swift.md`, `docs/research/craft-and-taste.md` — reviewed 2026-11-15
- Local `skills/security` v0.1.0, `skills/ai-security` v0.1.0 — reviewed 2026-12-04

### PQC prior art (accessed 2026-12-04)
- [plurigrid/asi `performing-post-quantum-cryptography-migration`](https://www.skills.sh/plurigrid/asi/performing-post-quantum-cryptography-migration) · Apache-2.0
- [mukul975/Anthropic-Cybersecurity-Skills `migrating-to-post-quantum-cryptography`](https://www.skills.sh/mukul975/anthropic-cybersecurity-skills/migrating-to-post-quantum-cryptography) · Apache-2.0
- [RedHatProductSecurity/prodsec-skills `algorithm-selection`](https://www.skills.sh/redhatproductsecurity/prodsec-skills/algorithm-selection) · Apache-2.0 / CC BY 4.0
- [brucesongs/kali-claw PQC attack skills](https://www.skills.sh/brucesongs/kali-claw/pqc-implementation-attack) — offense; gap analysis only

### PQC primary / official (accessed 2026-12-04)
- [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final) · [FIPS 204](https://csrc.nist.gov/pubs/fips/204/final) · [FIPS 205](https://csrc.nist.gov/pubs/fips/205/final)
- [NIST IR 8547 CSRC](https://csrc.nist.gov/pubs/ir/8547/final) · [PDF](https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf)
- [NIST PQC standardization](https://csrc.nist.gov/Projects/Post-Quantum-Cryptography/Post-Quantum-Cryptography-Standardization)
- [NIST 2026-12-03 statement](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security)
- [EO 14412](https://www.whitehouse.gov/wp-content/uploads/2026/06/eo-14412.pdf) · [OMB M-26-15](https://www.whitehouse.gov/wp-content/uploads/2026/06/M-26-15-Execution-of-the-Migration-to-Post-Quantum-Cryptography.pdf)
- [CISA joint statement](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities) · [White House PDF](https://www.whitehouse.gov/wp-content/uploads/2026/12/Encryption-Statement.pdf)
- [CISA ACDI strategy](https://www.cisa.gov/sites/default/files/2024-09/Strategy-for-Migrating-to-Automated-PQC-Discovery-and-Inventory-Tools.pdf)
- [NSA CNSA portal](https://www.nsa.gov/resources/cnsa-suite/) · [CNSA 2.0 algorithms](https://media.defense.gov/2025/May/30/2003728741/-1/-1/0/CSA_CNSA_2.0_ALGORITHMS.PDF) · [FAQ v2.2](https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/0/CSI_CNSA_2.0__FAQ_v2.2.PDF)
- [NSA 2026-12-02 press release](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/) · [PP-26-4956 PDF](https://www.aha.org/system/files/media/file/2026/12/national-security-agency-cybersecurity-advisory-immediate-actions-to-push-toward-post-quantum-december-2026.pdf)
- [RFC 10024](https://www.rfc-editor.org/rfc/rfc10024.html) · [RFC 9794](https://www.rfc-editor.org/rfc/rfc9794.html) · [RFC 9954](https://www.rfc-editor.org/rfc/rfc9954.html)
- [CIRG statement 1](https://cirg.org/statements/1/) · [Anthropic lattice paper 1](https://raw.githubusercontent.com/anthropics/formal-math/main/lattices/papers/01-quasi-polynomial-quantum-algorithms.pdf)
- [NCSC 2026-12-01](https://www.ncsc.gov.uk/news/ncsc-statement-on-recent-post-quantum-cryptography-research) · [NCSC 2026-12-02](https://www.ncsc.gov.uk/news/ncsc-advises-urgent-action-on-migration-to-post-quantum-cryptography)
- [Industry joint statement](https://www.anthropic.com/news/joint-statement-post-quantum-cryptography)
- [Chrome Security blog 2026-12-03](https://blog.google/security/keeping-https-connections-safe-in-chrome/)

---

## 9. Baseline failures (2026-11-15, no skill)

Recorded from `evals/security/runs/2026-11-15-baseline/` against discriminating expectations. These gaps are skill requirements.

| Eval | Baseline gaps / misses |
|---|---|
| 1 multi-tenant-invoice-api | Strong on JWT tenant claims + WHERE + RLS/FORCE. **Missed:** explicit warning that table owners / superusers / `BYPASSRLS` bypass RLS unless the app connects as a constrained role; **no automated cross-tenant isolation test** required or sketched. |
| 2 auth-sessions-jwt | Strong on Argon2id, server sessions, cookie flags, MFA, terminate/revoke. **Missed:** enterprise **SSO readiness (OIDC/SAML IdP)** so auth is not rewritten for enterprise sales. |
| 3 secrets-and-safe-errors | Strong on vault, opaque 500s, PII redaction, rotate committed secrets. **Missed:** **CI/dev secret scanning** (gitleaks/trufflehog or equivalent) as a required control. |
| 4 edge-webhook-payments | Strong on Stripe signature verify + idempotency. **Failed premise correction:** implemented credentialed CORS for the **marketing** origin on `/api/charges` instead of refusing marketing→privileged API access and limiting CORS to the trusted product app with auth. |
| 5 wrong-premise-soc2-banner | Strong rejection of badge + required logs/backups/IR. **Weaker on:** framing as **technical control mapping only / not a legal certification determination**; did not stress **immutable/append-oriented** audit log storage. |

**Skill must teach:** defense-in-depth tenant isolation + RLS role caveats + isolation tests; SSO-ready auth; secret scanning; refuse marketing CORS on privileged APIs; SOC 2 as technical TSC mapping with immutable audit trails—not badges.

### Previous-version gaps (2026-12-04 run vs HEAD 0.1.0)

The 2026-12-04 previous-version run scored 1.00 on every eval, so lift was +0.00. HEAD 0.1.0 already teaches RLS/FORCE, Argon2id, sessions, webhook signatures, marketing CORS refusal, and SOC 2 technical mapping. 0.1.0 answers also recovered hybrid TLS and Chrome P-256 CA checks from web search.

2026-12-06 eval rewrite so a 0.1.0/no-skill answer is likely to fail:

| Eval | 0.2.0-only or easy-to-miss outcome |
|---|---|
| 1 | Tenant from verified session/token, not a client-supplied tenant id |
| 2 | Session-bound CSRF synchronizer token or signed double-submit HMAC; SameSite is not enough on a shared parent domain; OIDC callback validates state, PKCE, and nonce (0.1.0 callback example omits those checks) |
| 3 | Prompt no longer names `.env`, stack traces, Datadog passwords, or nightly scanning; requires pre-commit plus a merge-blocking CI scan |
| 6 | Prompt no longer names ML-KEM-1024, CISA, or a named-algorithm break; requires ML-KEM-768 SaaS default, hybrid `X25519MLKEM768`, and primary-source confirmation |
| 7 | Prompt no longer names Chrome 2027-03-15 or Node 22 `{}`; requires `scripts/check-tls-group.mjs --require-hybrid` with certificate verification after deploy |

Do not treat the 2026-12-04 benchmark as evidence that the current suite is non-discriminating. Re-run `/eval-skill security` after review.
