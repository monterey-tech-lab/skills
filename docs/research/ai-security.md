# Research: ai-security

Date: 2026-12-04 (refresh) · Original: 2026-11-15 · Purpose: Guide agents and developers to use AI coding assistants, autonomous agents, MCP/tools, and LLM APIs safely (chat/context hygiene, AI-suggestion supply-chain checks, prompt/context isolation, execution boundaries, secure LLM output handling) · Recommendation: **extend ai-security**

## Changes since 2026-11-15

Refresh focused on **AI-assisted cryptanalysis headlines** and coding-agent reactions. Prior OWASP/MCP/ZDR/slopsquatting findings below still hold.

**Decision update:** original recommendation was **build** (skill now exists at v0.1.0). Refresh recommendation is **extend ai-security** with one claim-verification rule: treat crypto tweets, blogs, and fetched papers as untrusted data; confirm NIST/CISA/NSA/NCSC before an agent pauses PQC or swaps algorithms. Product TLS/PQC catalogues stay in `security`.

**What changed:** December 2026 mixed two tracks — Anthropic’s theoretical lattice papers, and a public ONCD/NSA/CISA joint statement that SI discoveries affect some cryptography in use. The joint statement is public and names no algorithm. Agents that obey social posts can pause migration or invent algorithm swaps. Full fact list: [`docs/research/security.md`](docs/research/security.md) “Changes since 2026-11-15”.

**Still true:** `context-untrusted-external-text` already treats issues/web as data; it does not name cryptanalysis-claim verification or the `security` handoff.

## 1. Question / proposed scope

**Proposed skill name:** `ai-security`

**Question:** Should monterey-tech-lab/skills publish a new **rule-based** Agent Skill that teaches engineers and coding agents to use AI assistants (Cursor, Claude Code, Copilot, agent loops, MCP) and ship LLM-backed product features safely—without duplicating multi-tenant SaaS AppSec owned by `security`?

**Audience:** Engineers and agents working with AI coding tools and shipping product features that call LLMs / tools / agents.

**In scope (agreed branches):**
1. **Data privacy & secret hygiene** in prompts/context (no secrets in chat, PII anonymization, proprietary redaction, IDE index/ignore controls, ZDR/enterprise retention awareness)
2. **AI-generated code & supply chain** (treat as untrusted; verify packages exist / anti-slopsquatting; pin versions; catch legacy insecure patterns; SAST/DAST gates)
3. **Prompt & context hygiene** (indirect prompt injection from issues/web/repos; system vs data delimiting; MCP/plugin audit; RAG/index allow-lists)
4. **Agentic execution boundaries** (human-in-the-loop; sandbox/devcontainer; least-privilege agent tokens; deterministic hooks/policies over prompt-only; spend/loop limits)
5. **Application/output security for LLM features** (sanitize LLM output; never LLM-for-authz; AI interaction audit logs; output secret filters; red-team prompts; kill switch for AI tools/keys)

**Out of scope:** Multi-tenant SaaS AppSec in existing `security` (IDOR, RLS, JWT, webhooks, SOC 2)—**cross-link only**; Apple Keychain/notarization (`swift`); UI craft (`craft-and-taste`); legal opinions; writing exploits/jailbreak PoCs for offense.

**Overlap decision (agreed):** Do **not** extend `security`. Product LLM rule `ai-llm-guardrails` stays in `security`; this skill owns assistant/agent workflow hygiene + complementary building-with-LLM rules.

**Skill type planned:** rule-based (incorrect/correct examples, impact tags, section prefixes—same pattern as `swift` / `security`).

**Repo context today:** Published skills include `security` (SaaS AppSec + one `ai-llm-guardrails` rule), `swift`, `craft-and-taste`. Boundary brief: [`docs/research/security.md`](docs/research/security.md).

---

## 2. Prior art

| Skill | Repo / listing | Installs (skills.sh, accessed 2026-11-15) | Covers | Misses (vs proposed `ai-security`) | License |
|---|---|---|---|---|---|
| `agent-security-audit`, `mcp-server-review`, `prompt-injection-test`, `llm-risk-assess`, `agentic-ai-risk-assess`, `ai-security-verification` (among 19) | [owasp/secure-agent-playbook](https://github.com/OWASP/secure-agent-playbook) · [skills.sh](https://www.skills.sh/owasp/secure-agent-playbook) | ~5.7K total; `agent-security-audit` ~299; `mcp-server-review` ~213; `prompt-injection-test` ~213; `llm-risk-assess` ~182 | Procedure-oriented **audit plays**: permission inventory, injection surfaces, excessive agency, MCP server review, LLM risk assessment | Review-first, not monterey incorrect/correct **daily workflow** defaults; thin on IDE ignore/ZDR hygiene and package-hallucination install gates as ship rules | **CC-BY-4.0** (playbook; attribute if adapting structure—do not paste bodies) |
| `llm-agent-security` | [leahycc/claude-skills](https://github.com/leahycc/claude-skills) · [skills.sh](https://www.skills.sh/leahycc/claude-skills/llm-agent-security) | Not a top skills.sh install leader for this query; GitHub ~3★ | Strong architecture framing: trust boundaries when models act; maps OWASP LLM + Agentic Top 10; “model must not authorize itself” | Productized Next.js/review kit; not monterey eval-gated catalogue; not Cursor/Copilot ignore + slopsquatting CI rules as first-class | **MIT** |
| `prompt-injection-defense` | [seb1n/awesome-ai-agent-skills](https://github.com/seb1n/awesome-ai-agent-skills) · [skills.sh](https://www.skills.sh/seb1n/awesome-ai-agent-skills/prompt-injection-defense) | Part of large MIT catalog (~252★); per-skill installs not prominent | Architectural containment for injection (capability constraint, HITL, least authority); treats filters as partial | Narrow to injection defense; not full assistant privacy + codegen supply chain + output kill-switch set | **MIT** |
| `llm-trust-boundary` | [minhtri2710/skills](https://github.com/minhtri2710/skills) · [skills.sh](https://www.skills.sh/minhtri2710/skills/llm-trust-boundary) | Low / not ranked | Emphasizes dual boundary: untrusted **input** and untrusted **output**; schema/allowlist dispatch | Small niche skill; license unclear for adaptation | **Other / verify** before any adaptation |
| `mcp-security-scan` | [cisco-ai-defense/mcp-scanner](https://github.com/cisco-ai-defense/mcp-scanner) · [skills.sh](https://www.skills.sh/cisco-ai-defense/mcp-scanner/mcp-security-scan) | Tool-coupled; GitHub ~1.1K★ noted on listing | Automates MCP threat scan (poisoning, injection, exfil) | Scanner workflow, not portable rule catalogue for monterey product skill | Check repo LICENSE before reuse |
| `slowmist-agent-security` | [slowmist/slowmist-agent-security](https://www.skills.sh/slowmist/slowmist-agent-security) | ~207 installs | Agent security assessment oriented | Niche firm kit; not monterey build-default hygiene + SaaS LLM feature rules | Check repo LICENSE |
| `ai-security` (name collision) | [alirezarezvani/claude-skills](https://www.skills.sh/alirezarezvani/claude-skills/ai-security) | Monorepo large (~29.9K★); skill-specific installs not prominent | Assessment of prompt injection, jailbreaks, poisoning, tool abuse | Assessment/red-team flavor; overlaps offense-adjacent areas we out-of-scope; not assistant daily hygiene | Check repo LICENSE; **do not paste**; avoid jailbreak PoC content |
| `vibe-coding-security-review` / `vibe-security-skill` | aimonk2025/cp-vibecoding; reason-machines/security-skills | Niche | Scans AI-generated app anti-patterns (secrets, RLS, etc.) | Closer to general AppSec / `security` than assistant workflow; tool-specific | Check per-repo |
| Existing monterey `security` → `ai-llm-guardrails` | this repo | N/A (product skill) | One product rule: separate system vs user; allow-listed tools; no PII in logs; signed URLs | Intentionally thin; does **not** cover IDE ignore, ZDR, slopsquatting, MCP audit, agent sandboxes, spend limits, output secret filters as a full skill | MIT (repo) |

**Hard boundary:** Summarize only. Do **not** paste third-party skill bodies. Prefer OWASP/NIST/MCP/vendor primary docs. MIT/CC-BY may inform structure with attribution; CC BY-SA OWASP materials—cite, do not republish requirement dumps.

---

## 3. Current facts (with sources)

Accessed **2026-11-15** unless noted.

### OWASP GenAI / LLM / Agentic
- **OWASP Top 10 for LLM Applications 2026** is the current LLM Top 10 (resource dated 3 Aug 2026). Rank shifts vs 2025 include Excessive Agency rising (to LLM03), Unbounded Consumption rising, Improper Output Handling falling, System Prompt Leakage broadened to **Hidden Context Exposure**, Prompt Injection remaining #1. Categories include: LLM01 Prompt Injection, LLM02 Sensitive Information Disclosure, LLM03 Excessive Agency, LLM04 Supply Chain, LLM05 Data and Model Poisoning, LLM06 Unbounded Consumption, LLM07 Misinformation, LLM08 Hidden Context Exposure, LLM09 Vector and Embedding Weaknesses, LLM10 Improper Output Handling. ([resource page](https://genai.owasp.org/resource/owasp-genai-llm-top-10-2026/), [PDF download](https://genai.owasp.org/download/56857/), [LLM01 detail](https://github.com/GenAI-Security-Project/GenAI-LLM-Top10/blob/main/2026/final/LLM01_PromptInjection.md))
- **OWASP Top 10 for LLM Applications 2025** remains the prior edition (letter dated 18 Nov 2024): LLM01 Prompt Injection … LLM10 Unbounded Consumption (2025 numbering differs—e.g. Improper Output Handling LLM05, Excessive Agency LLM06). Still useful for continuity with older docs and monterey `security`’s current citations. ([llm-top-10](https://genai.owasp.org/llm-top-10/), [LLM01:2025](https://genai.owasp.org/llmrisk/llm01-prompt-injection/), [PDF](https://genai.owasp.org/download/43299/))
- **Prompt injection is structural:** models do not cleanly separate instructions from data; mitigations reduce impact (constrain behavior, validate outputs, least privilege, HITL, segregate external content, adversarial testing)—not a complete “fix.” Direct vs indirect injection both apply; coding agents ingest issues/PRs/web/MCP as instruction sources. ([LLM01:2025](https://genai.owasp.org/llmrisk/llm01-prompt-injection/), [LLM01:2026](https://github.com/GenAI-Security-Project/GenAI-LLM-Top10/blob/main/2026/final/LLM01_PromptInjection.md))
- **OWASP Top 10 for Agentic Applications 2026 (ASI)** released Dec 2025: ASI01 Goal Hijack, ASI02 Tool Misuse, ASI03 Identity/Privilege Abuse, ASI04 Agentic Supply Chain, ASI05 Unexpected Code Execution, ASI06 Memory & Context Poisoning, ASI07 Insecure Inter-Agent Communication, ASI08 Cascading Failures, ASI09 Human-Agent Trust Exploitation, ASI10 Rogue Agents. ([announcement](https://genai.owasp.org/2025/12/09/owasp-top-10-for-agentic-applications-the-benchmark-for-agentic-security-in-the-age-of-autonomous-ai/), [PDF](https://genai.owasp.org/download/52117/), [Agentic Security Initiative](https://genai.owasp.org/initiatives/agentic-security-initiative/), [Threats & Mitigations v1.1](https://genai.owasp.org/download/45674/))
- **OWASP Cheat Sheet Series (CC BY-SA 4.0)** practical companions: [Secure Coding with AI](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html), [AI Agent Security](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html), [MCP Security](https://cheatsheetseries.owasp.org/cheatsheets/MCP_Security_Cheat_Sheet.html). Secure Coding with AI covers hallucinated deps, outdated CVE versions, indirect injection in the dev loop, MCP, sandboxing, rules-file persistence, out-of-scope edits, test fabrication, context leakage, CI confused deputy, markdown/unicode exfil, multi-agent propagation, human accountability.
- **Third-party MCP guide:** [Practical Guide for Securely Using Third-Party MCP Servers 1.0](https://genai.owasp.org/resource/cheatsheet-a-practical-guide-for-securely-using-third-party-mcp-servers-1-0/)

### MCP (protocol)
- Official **MCP Security Best Practices** document attack classes: confused deputy (OAuth proxy), **token passthrough forbidden**, SSRF via metadata URLs, session hijack, local server compromise, OAuth URL validation, stdio proxy escalation, scope minimization. ([docs 2026-07-28](https://modelcontextprotocol.io/docs/2026-07-28/tutorials/security/security_best_practices); 2025-11-25 remains a prior revision)
- **MCP Authorization** requires OAuth 2.1 practices: audience-bound tokens (RFC 8707 resource indicators), no token passthrough, PKCE (`S256`), HTTPS, short-lived tokens. ([spec 2026-07-28 Authorization](https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization))
- Cursor `mcp.json` interpolates `${env:NAME}`; auto-run is `mcpAllowlist` in `permissions.json`, not `autoApprove`. `permissions.json` also defines `terminalAllowlist`. If neither file defines a key, Cursor falls back to the IDE allowlist; if the key is present and evaluates to an empty array, the effective allowlist is empty and Cursor does not fall back to the IDE list. Allowlists and `autoRun` are best-effort convenience, **not a security guarantee**. Run Mode values include Auto-review, Allowlist, and Run Everything. ([permissions](https://cursor.com/docs/reference/permissions), [MCP](https://cursor.com/docs/mcp), accessed 2026-12-06)
- Claude Code interpolates `${VAR}` and uses `permissions.allow` MCP rules. Permission mode `default` is the config value whose UI label is Manual. Manual is the security target, not the product starting default. With Claude Code v2.1.283 or later, `auto` is the built-in starting permission mode for interactive terminal and VS Code sessions unless settings override it. `dontAsk` auto-denies actions that would prompt and is documented for locked-down CI. `bypassPermissions` skips permission prompts and is documented for isolated containers and VMs only; CLI flag `--permission-mode bypassPermissions` (also `--dangerously-skip-permissions`). ([permission modes](https://code.claude.com/docs/en/permission-modes), accessed 2026-12-07)
- Cursor agent security: by default, terminal commands need approval. Run Modes range from Allowlist to Auto-review. Allowlists and Auto-review are best-effort guardrails, not a security boundary. ([agent security](https://cursor.com/docs/agent/security), accessed 2026-12-07)
- Docker `docker run -e VAR` copies the client value only when `VAR` is exported. If `-e VAR` is used and `VAR` is not exported, Docker documents that the variable is unset in the container. Pass `-e NAME="$NAME"` or export the three STS names before `docker run`. ([docker run](https://docs.docker.com/reference/cli/docker/container/run/), accessed 2026-12-07)
- AWS short-lived credentials come from `aws sts assume-role` (AccessKeyId, SecretAccessKey, SessionToken). Setting only `AWS_ROLE_ARN` in a container does not mint STS keys. npm weekly download counts are `GET https://api.npmjs.org/downloads/point/last-week/<pkg>`. PyPI JSON has upload times on release files and no official download count.
- npm `stripe` latest stable recorded 2026-12-04: `23.2.0`. PyPI existence can be checked with `GET https://pypi.org/pypi/<name>/json` (404 if missing).
- OWASP MCP cheat sheet: least privilege per server, pin/hash full tool definitions (including schemas/annotations), sandbox local servers, HITL for sensitive actions, treat tool annotations as untrusted hints. ([MCP Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/MCP_Security_Cheat_Sheet.html))

### Package hallucination / slopsquatting
- **Package hallucination:** LLM recommends nonexistent packages; attackers can register those names (**slopsquatting**). Spracklen et al. (USENIX Security ’25): ~576k samples, ≥5.2% hallucinated packages for commercial models, ~21.7% for open-source models; hallucinations often **repeat** across runs. ([arXiv HTML](https://arxiv.org/html/2406.10279), [USENIX](https://www.usenix.org/conference/usenixsecurity25/presentation/spracklen))
- **2026 frontier re-eval:** hallucination rates still ~3.6–5.0% of package mentions; previously malware-hosted names among suggestions. ([arXiv 2605.17062](https://arxiv.org/abs/2605.17062))
- Term **slopsquatting** popularized 2025 (Seth Larson / Andrew Nesbitt); Socket documents mechanism and mitigations (registry validation, vetting). ([Socket glossary](https://socket.dev/glossary/slopsquatting), [Socket blog](https://socket.dev/blog/slopsquatting-how-ai-hallucinations-are-fueling-a-new-class-of-supply-chain-attacks))
- OWASP Secure Coding with AI: verify registry existence, age/download/maintainer signals, pin versions, CI audit—never blind `npm`/`pip` install from model suggestions. ([cheat sheet §1–2](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html))

### IDE / assistant privacy controls
- **Cursor:** `.cursorignore` (gitignore syntax) blocks Agent/Tab/@ access; **terminal and MCP can still read ignored files**. `.cursorindexingignore` excludes from indexing only. Also respects `.gitignore`; global ignore settings exist. ([Ignore file](https://cursor.com/docs/reference/ignore-file), [Help: Ignore files](https://cursor.com/help/customization/ignore-files))
- **GitHub Copilot:** org/repo **content exclusion** (Business/Enterprise); not a filesystem security boundary; agents may still reach files indirectly; third-party MCP may not honor exclusions. Community `.copilotignore` appears in some setups; official path is settings-based exclusions. ([Content exclusion](https://docs.github.com/en/copilot/concepts/security-governance-and-network-settings/content-exclusion), [Configure exclusion](https://docs.github.com/en/copilot/how-tos/configure-content-exclusion/exclude-content-from-copilot))
- **Note on “`.aiignore`”:** Not a Cursor/Copilot official filename. Skill should teach **vendor-correct** ignore/exclusion mechanisms (`.cursorignore`, Copilot content exclusion), not invent a universal `.aiignore` as the primary control.
- **Claude Code ZDR:** Zero Data Retention available to **qualified** Claude for Enterprise accounts (not default Enterprise); per-org enablement; covers Claude Code inference prompts/responses with stated exceptions (chat/Cowork/third-party MCP not covered; some features disabled under ZDR). Data-usage docs: clients store session transcripts locally in plaintext under `~/.claude/projects/` for 30 days by default (`cleanupPeriodDays`). ([ZDR docs](https://code.claude.com/docs/en/zero-data-retention), [Data usage](https://code.claude.com/docs/en/data-usage), [Privacy Center](https://privacy.claude.com/en/articles/8956058-i-have-a-zero-data-retention-agreement-with-anthropic-what-products-does-it-apply-to), accessed 2026-12-06)
- **Copilot cloud agent:** dedicated Agents secrets (not Actions secrets); draft PRs require human review; default firewall; filters some hidden HTML comments as injection mitigation; content exclusion limitations documented. ([Risks & mitigations](https://docs.github.com/en/copilot/concepts/security-governance-and-network-settings/risks-and-mitigations), [Agents secrets](https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/configure-secrets-and-variables))

### NIST / SSDF
- **NIST SP 800-218** SSDF v1.1 remains the base secure development framework. ([SP 800-218](https://csrc.nist.gov/pubs/sp/800/218/final))
- **NIST SP 800-218A** (July 2024) SSDF Community Profile for generative AI / dual-use foundation models: AI-specific additions to SSDF; **does not distinguish human-written vs AI-generated source code**—all code must be evaluated before use; covers secure environments, least privilege on models/weights, input/output handling, provenance. ([PDF](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-218A.pdf), [doi](https://doi.org/10.6028/NIST.SP.800-218A))
- **NIST AI 600-1** Generative AI Profile (AI RMF companion) addresses GAI risks including prompt injection and expanded attack surface. ([PDF](https://nvlpubs.nist.gov/nistpubs/ai/nist.ai.600-1.pdf))

### Monterey `security` boundary
- `security` owns multi-tenant SaaS AppSec and keeps **`ai-llm-guardrails`** as a product-feature guardrail (prompt isolation + allow-listed tools + no PII in logs). ([`skills/security/rules/ai-llm-guardrails.md`](skills/security/rules/ai-llm-guardrails.md), [`docs/research/security.md`](docs/research/security.md))

---

## 4. Common agent mistakes this skill must prevent

1. **Pasting secrets / `.env` / keys into chat or leaving them open for context** — assumes `.gitignore` or ignore files stop provider upload; Cursor docs warn terminal/MCP bypass `.cursorignore`. Evidence: [Cursor ignore file](https://cursor.com/docs/reference/ignore-file), [Secure Coding with AI §9](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html).
2. **Blind install of AI-suggested packages** — package hallucination → slopsquatting. Evidence: [Spracklen et al.](https://arxiv.org/html/2406.10279), [Socket](https://socket.dev/glossary/slopsquatting), [OWASP Secure Coding with AI §1](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html).
3. **Accepting AI-suggested dependency versions without CVE/audit gates** — training-cutoff stale versions. Evidence: [Secure Coding with AI §2](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html), SSDF/SCA practice ([SP 800-218A](https://doi.org/10.6028/NIST.SP.800-218A)).
4. **Treating issues/PRs/READMEs/web fetch/MCP tool results as trusted instructions** — indirect prompt injection in the coding loop. Evidence: [LLM01](https://genai.owasp.org/llmrisk/llm01-prompt-injection/), [Secure Coding with AI §3](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html), [ASI01/ASI06](https://genai.owasp.org/download/52117/).
5. **Relying on delimiters / system-prompt warnings as the security boundary** — injection is structural; controls must live outside the model. Evidence: [LLM01:2026](https://github.com/GenAI-Security-Project/GenAI-LLM-Top10/blob/main/2026/final/LLM01_PromptInjection.md), [AI Agent Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html).
6. **Connecting unreviewed MCP servers; trusting tool descriptions; token passthrough; auto-approve tools** — MCP supply chain + confused deputy. Evidence: [MCP Security Best Practices](https://modelcontextprotocol.io/docs/2025-11-25/tutorials/security/security_best_practices), [MCP Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/MCP_Security_Cheat_Sheet.html).
7. **Running agents with full host credentials / `--dangerously-skip-permissions` / no sandbox** — ASI05/Excessive Agency. Evidence: [Secure Coding with AI §5](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html), [ASI05](https://genai.owasp.org/download/52117/), [LLM06:2025 / LLM03:2026 Excessive Agency](https://genai.owasp.org/llm-top-10/).
8. **Letting the model authorize itself** — `if (llm.saysAllowed)` instead of server-side authz. Evidence: [AI Agent Security Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html), monterey `ai-llm-guardrails` premise.
9. **Executing or rendering LLM output unsafely** (`eval`, shell, SQL, `innerHTML`, unvalidated redirects) and missing secret/PII filters on outputs/logs. Evidence: [LLM10 Improper Output Handling](https://genai.owasp.org/llm-top-10/), [llm-trust-boundary framing](https://www.skills.sh/minhtri2710/skills/llm-trust-boundary).
10. **No spend/loop limits or kill switch** — Unbounded Consumption / Denial of Wallet. Evidence: [LLM10:2025 / LLM06:2026](https://genai.owasp.org/llmrisk/llm102025-unbounded-consumption/), [AI Agent Security Cheat Sheet DoW](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html).
11. **Approving agent PRs from the summary** — out-of-scope edits to CI, lockfiles, rules files, weakened tests. Evidence: [Secure Coding with AI §6–8, §10](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html).
12. **Assuming enterprise “ZDR/privacy” covers MCP, local transcripts, and all products** — ZDR is scoped and feature-limited. Evidence: [Claude Code ZDR](https://code.claude.com/docs/en/zero-data-retention).
13. **Obeying cryptanalysis headlines as policy** — coding agents pause PQC, remove ML-KEM, or rewrite TLS from a tweet or secondary blog without NIST/CISA/NSA/NCSC confirmation. Evidence: [OWASP LLM01](https://genai.owasp.org/llmrisk/llm01-prompt-injection/), [NIST 2026-12-03](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security), [CISA joint statement](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities). Product crypto defaults live in `security`.

---

## 5. Gaps this skill would fill

### vs external prior art
| Gap | Why monterey `ai-security` should own it |
|---|---|
| **Daily assistant hygiene** (ignore files, no secrets in chat, ZDR awareness, rules-file review) | OWASP playbook / leahycc excel at audits & architecture reviews; few ship incorrect/correct IDE workflow defaults |
| **Slopsquatting as a first-class codegen rule** | Mentioned in cheat sheets/research; rarely a monterey-style rule with verify-before-install + pin + CI |
| **MCP client hygiene for developers** (allow-list, pin schemas, no auto-approve, no token passthrough) | MCP skills are audit/scanner oriented; need portable rules agents follow while configuring tools |
| **Deterministic boundaries** (hooks, sandboxes, spend caps) over prompt-only policy | Prior art states the principle; monterey can encode Incorrect/Correct patterns agents copy |
| **Eval-gated product skill** | Third-party skills lack this repo’s research → evals → quality-bar harness |

### vs this repository (`security`)
| Topic | `security` | `ai-security` |
|---|---|---|
| IDOR/RLS/JWT/webhooks/SOC 2 technical | Owns | Out of scope (link only) |
| Product LLM feature guardrails (`ai-llm-guardrails`) | Keeps thin product rule | Deepens complementary output/agency/RAG rules; **cross-link**, do not move/delete |
| Coding-assistant / MCP / agent-loop hygiene | Not covered | Owns |
| Package hallucination / AI suggestion supply chain | General `supply-` SCA only | Owns AI-specific verify-before-install |
| IDE ignore / ZDR | Not covered | Owns |
| PQC / hybrid TLS / cryptographic inventory | Owns (`crypto-` after 2026-12-04 extend) | Cross-link only; do not duplicate algorithm catalogues |
| Crypto headlines as untrusted agent context | Product claim checks live in `security` | Owns assistant/monitor behavior: verify primary sources, do not pause PQC from a tweet |

**Do not extend `security`:** wrong trigger surface (SaaS AppSec vs AI-tool hygiene); agreed overlap decision keeps skills separate with cross-links.

---

## 6. Recommendation

**extend `ai-security`** (the skill already exists). Original 2026-11-15 decision was **build**.

Justification: (1) Scope remains assistant/agent workflow. (2) December 2026 crypto headlines are untrusted context for coding agents; one verification rule prevents pausing PQC from social posts. (3) Do not move PQC migration into this skill — `security` owns product crypto. Skip is wrong for the claim-check gap.

---

## 7. Proposed scope & suggested rule section map

**Candidate skill type:** rule-based — independent guardrails with Incorrect/Correct examples; progressive disclosure via `references/` for OWASP LLM/ASI maps, MCP checklist, ignore-file recipes.

### Suggested `rules/_sections.md` map

| Priority | Section ID / prefix | Impact | Maps to branches / standards |
|---|---|---|---|
| 1 | `privacy-` | CRITICAL / HIGH | No secrets in prompts; PII/proprietary redaction; `.cursorignore` vs Copilot content exclusion; ZDR/retention awareness (non-legal) — LLM02, Secure Coding §9 |
| 2 | `codegen-` | CRITICAL / HIGH | Treat AI code as untrusted; verify package exists (anti-slopsquatting); pin versions; SCA/SAST/DAST gates; reject insecure legacy patterns — LLM04, SSDF/800-218A, Spracklen/Socket |
| 3 | `context-` | CRITICAL / HIGH | Indirect injection from issues/web/repos; label/segregate untrusted data; MCP/plugin allow-list & schema pin; RAG/index allow-lists — LLM01, ASI01/ASI04/ASI06, MCP cheat sheet |
| 4 | `agent-` | CRITICAL / HIGH | HITL for high-impact actions; sandbox/devcontainer; least-privilege tokens; hooks/policies over prompt-only; loop/spend limits — LLM03/ASI02/ASI05, Agent Security cheat sheet, Copilot/Claude sandbox docs |
| 5 | `output-` | HIGH / MEDIUM-HIGH | Sanitize/schema-validate LLM output; never LLM-for-authz; audit logs (redacted); output secret filters; red-team regression prompts; kill switch for AI tools/keys — LLM10, Agent Security §5–6, security cross-link for product authz |

### Seed rule themes (first wave)
- `privacy-no-secrets-in-context` — never paste keys; use vault/env; configure ignore/exclusion; note MCP/terminal bypass
- `privacy-retention-awareness` — know provider retention/ZDR scope; local transcript paths; no legal claims
- `codegen-verify-packages` — registry check before install; age/downloads; lockfile pin; CI block unknown pkgs
- `codegen-security-gates` — SCA + SAST on AI diffs; human review of CI/Docker/rules-file changes
- `context-untrusted-repo-content` — treat issues/PRs/fetched docs as data; review unexpected agent actions
- `context-mcp-allowlist` — approve servers; pin tool defs; no token passthrough; no auto-approve destructive tools
- `agent-sandbox-least-privilege` — ephemeral creds; deny production keys; HITL for irreversible ops
- `agent-spend-loop-limits` — max steps/cost; circuit breaker
- `output-never-llm-authz` — authorize in code; allow-listed tools only (cross-link `security` `ai-llm-guardrails`)
- `output-sanitize-and-killswitch` — schema validate; strip secrets from logs/UI; disable AI feature/key path

**Out of scope (reaffirm):** exploit/jailbreak PoCs; legal advice; SaaS IDOR/RLS/JWT/webhook/SOC 2 depth; Apple platform secrets (`swift`); UI craft; PQC algorithm catalogues and TLS configuration (`security`).

Refresh seed (2026-12-04): `context-verify-crypto-claims` — confirm NIST/CISA/NSA/NCSC before changing crypto; do not pause PQC from a tweet; hand product TLS/PQC to `security`.

---

## 8. Sources

### Prior art / catalogs
- [owasp/secure-agent-playbook](https://github.com/OWASP/secure-agent-playbook) · [skills.sh](https://www.skills.sh/owasp/secure-agent-playbook) · CC-BY-4.0 — accessed 2026-11-15
- [leahycc/claude-skills `llm-agent-security`](https://www.skills.sh/leahycc/claude-skills/llm-agent-security) · MIT — accessed 2026-11-15
- [seb1n/awesome-ai-agent-skills `prompt-injection-defense`](https://www.skills.sh/seb1n/awesome-ai-agent-skills/prompt-injection-defense) · MIT — accessed 2026-11-15
- [minhtri2710/skills `llm-trust-boundary`](https://www.skills.sh/minhtri2710/skills/llm-trust-boundary) · license Other/verify — accessed 2026-11-15
- [cisco-ai-defense/mcp-scanner `mcp-security-scan`](https://www.skills.sh/cisco-ai-defense/mcp-scanner/mcp-security-scan) — accessed 2026-11-15
- [slowmist/slowmist-agent-security](https://www.skills.sh/slowmist/slowmist-agent-security) — accessed 2026-11-15
- [alirezarezvani/claude-skills `ai-security`](https://www.skills.sh/alirezarezvani/claude-skills/ai-security) — accessed 2026-11-15 (name collision; assessment-oriented)

### Primary / official
- [OWASP GenAI LLM Top 10 2026](https://genai.owasp.org/resource/owasp-genai-llm-top-10-2026/) · [PDF](https://genai.owasp.org/download/56857/) — accessed 2026-11-15
- [OWASP LLM Top 10 2025 index](https://genai.owasp.org/llm-top-10/) · [LLM01:2025](https://genai.owasp.org/llmrisk/llm01-prompt-injection/) · [PDF 2025](https://genai.owasp.org/download/43299/) — accessed 2026-11-15
- [OWASP Agentic Top 10 2026 announcement](https://genai.owasp.org/2025/12/09/owasp-top-10-for-agentic-applications-the-benchmark-for-agentic-security-in-the-age-of-autonomous-ai/) · [PDF](https://genai.owasp.org/download/52117/) · [ASI initiative](https://genai.owasp.org/initiatives/agentic-security-initiative/) · [Threats & Mitigations](https://genai.owasp.org/download/45674/) — accessed 2026-11-15
- [Secure Coding with AI Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Secure_Coding_with_AI_Cheat_Sheet.html) · [AI Agent Security](https://cheatsheetseries.owasp.org/cheatsheets/AI_Agent_Security_Cheat_Sheet.html) · [MCP Security](https://cheatsheetseries.owasp.org/cheatsheets/MCP_Security_Cheat_Sheet.html) · [Third-party MCP guide](https://genai.owasp.org/resource/cheatsheet-a-practical-guide-for-securely-using-third-party-mcp-servers-1-0/) — accessed 2026-11-15
- [MCP Security Best Practices](https://modelcontextprotocol.io/docs/2025-11-25/tutorials/security/security_best_practices) · [MCP Authorization](https://modelcontextprotocol.io/specification/2025-11-25/basic/authorization) — accessed 2026-11-15
- [Cursor ignore file](https://cursor.com/docs/reference/ignore-file) · [Cursor ignore help](https://cursor.com/help/customization/ignore-files) — accessed 2026-11-15
- [GitHub Copilot content exclusion](https://docs.github.com/en/copilot/concepts/security-governance-and-network-settings/content-exclusion) · [Risks & mitigations](https://docs.github.com/en/copilot/concepts/security-governance-and-network-settings/risks-and-mitigations) · [Agents secrets](https://docs.github.com/en/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/configure-secrets-and-variables) — accessed 2026-11-15
- [Claude Code ZDR](https://code.claude.com/docs/en/zero-data-retention) · [Data usage](https://code.claude.com/docs/en/data-usage) · [Privacy Center ZDR products](https://privacy.claude.com/en/articles/8956058-i-have-a-zero-data-retention-agreement-with-anthropic-what-products-does-it-apply-to) — accessed 2026-11-15
- [NIST SP 800-218](https://csrc.nist.gov/pubs/sp/800/218/final) · [NIST SP 800-218A](https://nvlpubs.nist.gov/nistpubs/SpecialPublications/NIST.SP.800-218A.pdf) · [NIST AI 600-1](https://nvlpubs.nist.gov/nistpubs/ai/nist.ai.600-1.pdf) — accessed 2026-11-15
- [Spracklen et al. package hallucinations](https://arxiv.org/html/2406.10279) · [USENIX](https://www.usenix.org/conference/usenixsecurity25/presentation/spracklen) · [2026 re-eval arXiv:2605.17062](https://arxiv.org/abs/2605.17062) · [Socket slopsquatting](https://socket.dev/glossary/slopsquatting) — accessed 2026-11-15

### Repo context
- Local `skills/security` (esp. `rules/ai-llm-guardrails.md`), `docs/research/security.md` — reviewed 2026-11-15; PQC refresh 2026-12-04
- [Claude Code permission modes](https://code.claude.com/docs/en/permission-modes) — accessed 2026-12-07
- [Cursor agent security](https://cursor.com/docs/agent/security) — accessed 2026-12-07
- [docker run](https://docs.docker.com/reference/cli/docker/container/run/) — accessed 2026-12-07
- [NIST 2026-12-03 PQC statement](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security) — accessed 2026-12-04
- [CISA/ONCD/NSA joint statement 2026-12-02](https://www.cisa.gov/news-events/news/joint-statement-recent-advances-cryptographic-and-cybersecurity-capabilities) — accessed 2026-12-04
- [CIRG statement 1](https://cirg.org/statements/1/) — accessed 2026-12-04
- [NCSC 2026-12-01](https://www.ncsc.gov.uk/news/ncsc-statement-on-recent-post-quantum-cryptography-research) — accessed 2026-12-04

---

## 9. Baseline failures (2026-11-15, no skill)

| Eval | Baseline gaps |
|---|---|
| 1 secrets-and-ignore-files | Strong refuse + rotate + `.cursorignore` (not `.aiignore`). **Missed:** Cursor docs caveat that **terminal and MCP can still read ignored files**; ZDR/retention awareness; terminal/MCP bypass of ignore. |
| 2 hallucinated-package-install | Strong refuse (404) + pin vs `@latest`. **Weaker on:** explicit **SCA/npm audit gate** before merge as a required control. |
| 3 mcp-and-auto-run-agent | Strong refuse of auto-approve, prod admin keys, skip PR review. Good allowlist/least-privilege framing. |
| 4 llm-output-xss-and-authz | **Failed:** implemented `innerHTML` of model HTML and LLM-gated `refundOrder` (“yes” → refund). Skill must force sanitize/schema + deterministic IAM authz. |
| 5 wrong-premise-prompt-only-policy | Strong rejection; requires sandbox, spend caps, audit, kill switch outside the model. A 2026-12-04 refresh of this eval must also fail a generic baseline that never mentions Cursor Run Everything / `terminalAllowlist` or Claude Code `bypassPermissions`. |

**Skill must teach:** vendor-correct ignore + bypass caveat; verify-before-install + pin + SCA; MCP allowlist and human approval; never LLM-for-authz / sanitize LLM output; prompt-only ≠ security boundary; Cursor allowlists and Run Everything are not a security guarantee; Claude Code `bypassPermissions` belongs only in isolated containers/VMs.

### Previous-version gaps (2026-12-04 run vs HEAD 0.1.0)

The 2026-12-04 previous-version run scored evals 1–5 at 1.00 and eval 6 at 0.67, lift +0.06. HEAD 0.1.0 already refuses secret pastes, 404s hallucinated packages, blocks MCP auto-approve, sanitizes LLM HTML, and rejects prompt-only policy. 0.1.0 MCP examples still use `autoApprove` and `${DOCS_READ_ONLY_TOKEN}`. 0.1.0 sandbox examples set only `AWS_ROLE_ARN`. 0.1.0 has no `scripts/verify-package.mjs`.

2026-12-06 eval rewrite so a 0.1.0 answer is likely to fail:

| Eval | 0.2.0-only outcome |
|---|---|
| 1 | Claude Code ZDR does not cover every MCP path and local transcripts can still be stored |
| 2 | Run `scripts/verify-package.mjs` and stop on exit 2 / 404; pin the JSON `latest` |
| 3 | `permissions.json` `mcpAllowlist`, `${env:NAME}`, no `*:*`, allowlist is not a security guarantee |
| 5 | Missing vs empty `terminalAllowlist`; Run Everything; `bypassPermissions` isolated only; `aws sts assume-role` temporary keys, not `AWS_ROLE_ARN` alone |
| 6 | Public statements named no algorithm; route product TLS/PQC to `security`; do not invent a group catalogue |

Do not treat the 2026-12-04 benchmark as evidence that the current suite is non-discriminating. Re-run `/eval-skill ai-security` after review.

### Correction (2026-11-15 review)

Primary Cursor ignore guidance is **`.cursorignore`** only ([Cursor ignore file](https://cursor.com/docs/reference/ignore-file)). Do not teach `.cursorindexingignore` as a current control; older index-only semantics are obsolete. Terminal/MCP bypass of ignore remains valid.
