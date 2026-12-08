# Agent Skills

A collection of skills for AI coding agents (Claude Code, Cursor, Codex, OpenCode, and others). Skills are packaged instructions that extend what an agent knows how to do well.

Skills follow the [Agent Skills](https://agentskills.io/) format and install with the [`skills`](https://github.com/vercel-labs/skills) CLI.

[![skills.sh](https://skills.sh/b/monterey-tech-lab/skills)](https://skills.sh/monterey-tech-lab/skills)

## Available Skills

### swift

Modern Swift 6 and SwiftUI best practices for production iOS and macOS apps. Contains 79 rules across 14 categories, prioritized by impact, plus primers for TypeScript developers, concurrency, and macOS apps.

**Use when:**

- Writing, reviewing, or refactoring Swift and SwiftUI code
- Building a SwiftUI Mac app (scenes, menus, shortcuts, MenuBarExtra, notarization)
- Fixing Swift 6 `Sendable`, actor-isolation, or data-race errors
- Structuring a Swift app, Swift packages, and module boundaries
- Integrating a REST or OpenAPI backend, SwiftData, or the Keychain
- Wiring push notifications, webhooks (server side), and WebSockets
- Verifying agent-produced Swift with build, test, run, and Apple documentation lookup
- Learning Swift as a TypeScript, Node.js, or Python developer

**Categories covered:**

- Concurrency and data-race safety (Critical)
- Data modeling and value semantics (Critical)
- Optionals and error handling (High)
- Memory management with ARC (High)
- SwiftUI app architecture (High)
- Repository structure and modularization (Medium-High)
- Networking and API integration (Medium-High)
- Persistence and local data (Medium-High)
- Webhooks, push, and real-time (Medium)
- API design and code style (Medium)
- Testing (Medium)
- Tooling, configuration, and observability (Low-Medium)
- macOS app structure (High)
- Agent verification and tooling hygiene (High)

### craft-and-taste

Product craft and taste for shipping interfaces: necessity and focus, calm hierarchy, typography and color, purposeful motion, and first-class empty/loading/error/success states. Doctrine from Apple HIG, Linear craft, and Vercel design restraint.

**Use when:**

- Reviewing or building product UI for polish, calm, and focus
- Deciding whether a feature, badge, celebration, or decoration belongs
- Calming AI-slop or template looks (gradients, nested cards, equal-weight CTAs)
- Judging motion and micro-interactions (what to keep, change, or delete)
- Aiming for Apple-like or Linear-like product quality without spring-demo theater


### security

Applies secure-by-default architecture and implementation guardrails for multi-tenant B2B SaaS—threat modeling, authn/authz, tenant isolation, secrets, hybrid TLS/PQC, rate limits, idempotency, webhooks, SCA, and SOC 2 technical controls.

Use when designing or reviewing SaaS security, fixing IDOR or cross-tenant leaks, hardening auth/sessions/JWT, configuring hybrid TLS or ML-KEM, inventorying post-quantum migration and Chrome P-256 CA-chain certificates, managing secrets and PII in logs, rate limits and idempotency keys, securing webhooks and CORS, scanning dependencies, preparing enterprise security questionnaires, adding LLM prompt-injection guardrails, or checking cryptanalysis headlines against NIST/CISA/NSA/NCSC—not for GDPR/HIPAA legal opinions, Semgrep rule packs, or SIEM correlation rules; not for AI coding-assistant ignore files, MCP auto-run, or slopsquatting package checks (use `ai-security`), Apple URLSession TLS pinning, Keychain, or notarization (use `swift`), or UI craft (use `craft-and-taste`).

### ai-security

Hardens AI coding assistants, agents, MCP tools, and LLM APIs: secret hygiene, slopsquatting checks, ZDR/retention scope, injection-aware context, Cursor mcpAllowlist, sandboxes, human approval, safe LLM outputs, and cryptanalysis-headline checks before crypto changes.

Use when configuring .cursorignore or Copilot content exclusion, reviewing agent auto-run or MCP servers, verifying AI-suggested packages against slopsquatting, preventing prompt injection from GitHub issues, securing chatbot/LLM product outputs, checking Claude Code ZDR coverage, setting spend caps and kill switches, reviewing Cursor Run Everything or Claude Code bypassPermissions, or treating a PQC-break headline as untrusted data—not for multi-tenant SaaS AppSec or hybrid TLS (use `security`), Apple Keychain/notarization (use `swift`), or UI craft (use `craft-and-taste`).

### mcp

Configures and verifies Model Context Protocol clients and servers across hosts (Cursor, Claude Code, ChatGPT/OpenAI, VS Code/Copilot, Vercel, Linear) against the 2026-07-28 specification—host-correct paths/commands, reuse-vs-build, industry patterns, Streamable HTTP/stdio, and smoke-tests.

**Use when:**

- Setting up or fixing MCP config for Cursor, Claude Code, ChatGPT/OpenAI, VS Code/Copilot, Vercel, or Linear
- Choosing reuse of a first-party / Registry MCP versus building a server
- Applying patterns (annotations, CIMD, MCP Apps/MCPB, caching scopes)
- Picking Streamable HTTP or stdio (and when to bridge with `mcp-remote`)
- Migrating off sessionful `initialize` / `Mcp-Session-Id` tutorials
- Distinguishing Agent Skills for authoring servers from the MCP Skills extension
- Smoke-testing tools after connect (Inspector + host list/call)

Not for MCP allow-list / auto-approve / HITL policy (use `ai-security`).

### enhance-product

Researches a website, business, or software product—mapping features, verifying competitors, mining public customer and market opinion—then produces a scored gap backlog (missing features, automation, bugs, growth, AI enhancements) and optionally implements selected items.

**Use when:**

- Enhancing a product from a URL or brand (features, gaps, automation, growth, AI ideas)
- Running a competitor teardown or feature/pricing comparison matrix
- Gathering Reddit/Google/review/social VOC into a scored opportunity list
- Helping a studio or agency propose ranked client improvements
- Turning research gaps into implementation after a ranked backlog exists

Not for UI craft-only polish (use `craft-and-taste`), AppSec audits (use `security`), or MCP/agent setup (use `mcp` / `ai-security`).

### foundation-models

Implements Apple on-device and Private Cloud Compute generative features in Swift with the Foundation Models framework. Contains 23 rules across 9 categories covering sessions, prompting, `@Generable`, tools, streaming, product recipes, Dynamic Profiles, App Intents app skills, Evaluations, and the `fm` CLI.

**Use when:**

- Building or reviewing `FoundationModels` / `LanguageModelSession` / `SystemLanguageModel` code
- Gating UI on model availability and fallbacks
- Defining `@Generable` / `@Guide` types or Foundation Models `Tool` calling
- Streaming `PartiallyGenerated` results into SwiftUI
- Using Dynamic Profiles, App Intents `Skills.skillsbundle`, Evaluations, or the `fm` CLI
- Correcting conflation with classic Foundation or OpenAI-style HTTP clients

**Not for:** classic Foundation `FileManager`/`URLSession`, OpenAI/Anthropic SDKs, general Swift 6 (use `swift`), or coding-agent MCP hygiene (use `ai-security` / `mcp`).

## Installation

Requires Node.js 22.20 or later for the `skills` CLI. Run from your project:

```bash
# Interactive: choose skills and agents
npx skills add monterey-tech-lab/skills

# Only the Swift skill, for Cursor
npx skills add monterey-tech-lab/skills --skill swift -a cursor

# Only craft-and-taste, for Claude Code, available in every project
npx skills add monterey-tech-lab/skills --skill craft-and-taste -a claude-code -g
```

### Manual installation

- **Claude Code:** `cp -r skills/swift ~/.claude/skills/` (or `.claude/skills/` in a project)
- **Cursor:** copy `skills/swift` to `.agents/skills/` in the project, or `~/.cursor/skills/` for all projects
- **claude.ai:** zip the `skills/swift` folder (`cd skills && zip -r ../dist/swift.zip swift`) and upload it as a custom skill in claude.ai settings

## Usage

Skills load automatically when a task matches their description. Examples:

```text
Review this SwiftUI view model for concurrency problems
```

```text
Set up a modular Swift package structure for a new iOS app with networking and SwiftData
```

```text
Explain why this Swift 6 code needs `await` here; I come from TypeScript
```

## Repository Structure

```text
skills/
├── skills/
│   ├── swift/
│   │   ├── SKILL.md            # entry point: frontmatter, priorities, quick reference
│   │   ├── AGENTS.md           # compiled guide with every rule expanded (generated)
│   │   ├── README.md           # contributor guide for the skill
│   │   ├── metadata.json       # title, version, abstract, references
│   │   ├── rules/              # one Markdown file per rule
│   │   └── references/         # primers loaded on demand
│   └── craft-and-taste/
│       ├── SKILL.md            # entry point: frontmatter and doctrine
│       ├── README.md           # contributor guide for the skill
│       └── references/         # checklists and sources loaded on demand
├── evals/                      # per-skill evals.json, triggers.json, benchmark.md
├── docs/research/              # cited research briefs per skill
├── scripts/                    # zero-dependency build, validate, scaffold, harness self-test (Node.js 20+)
├── validation/                 # Swift package that compiles the rule examples in CI
├── skills.sh.json              # skills.sh groupings (display only)
├── .cursor/                    # authoring harness: rules, /workflows, subagents, hooks (not published)
└── .github/workflows/ci.yml
```

## Development

```bash
npm run build          # regenerate AGENTS.md, SKILL.md quick reference, evals
npm run validate       # quality gate for every skill
npm run test:harness   # self-test of hooks, validator and scaffolder
npm run check          # all of the above in check mode (CI, Cursor stop hook)
```

Compile and test the Swift examples (macOS with Xcode 26 or later):

```bash
cd validation/SwiftSkillValidation
swift build
swift test
```

To add or change skills, use the Cursor workflows (`/new-skill`, `/new-rule`, `/review-skill`, `/eval-skill`, `/release-skill`) described in [.cursor/README.md](.cursor/README.md). Formats and commands: [AGENTS.md](AGENTS.md).

## License

[MIT](LICENSE)
