# Research: foundation-models

Date: 2026-11-29 · Purpose: Prior-art + primary-source brief for a new Agent Skill covering Apple’s Foundation Models framework (not classic Foundation) · Recommendation: **build**

## 1. Question / proposed scope

**Proposed skill name:** `foundation-models`

**Question:** Should monterey-tech-lab/skills publish a new **rule-based** Agent Skill that teaches engineers and agents to implement real Apple on-device / Private Cloud Compute generative features in Swift with the Foundation Models framework—including App Intents app skills and WWDC26 Dynamic Profiles / Evaluations / `fm` CLI / utilities—or extend / skip given existing art?

**Audience:** Swift/iOS/macOS engineers and coding agents shipping Apple Intelligence features.

**In scope (locked 1C):**
1. Core FM: `LanguageModelSession`, availability/fallbacks, prompting, `@Generable`/`@Guide`, `Tool` protocol, streaming
2. Real product recipes (summarize, extract, classify, structured generation in SwiftUI)
3. App Intents / Apple Intelligence system-wide app skills
4. WWDC26+: Dynamic Profiles, Foundation Models utilities package (skills API overview), Evaluations framework, `fm` CLI

**Out of scope:** classic Foundation (`URLSession`/`FileManager`), HIG Foundations/layout, non-Apple LLM SDKs, general Swift 6 (defer to `swift`), SaaS/agent LLM security (defer to `ai-security`/`security`), inventing utilities package symbol details without package source, Image Playground deep-dives.

**Overlap decision:** Do **not** extend `swift`. FM is a large, versioned framework with its own availability/PCC/agentic surface. Cross-link from `swift` later (“use `foundation-models` for on-device LLM”).

**Skill type:** rule-based.

---

## 2. Prior art

| Skill | Repo / listing | Installs (accessed 2026-11-29) | Covers | Misses vs proposed | License |
|---|---|---|---|---|---|
| `axiom-foundation-models` (+ ref/diag/evaluations) | [charleswiltgen/axiom](https://www.skills.sh/charleswiltgen/axiom/axiom-foundation-models); [CharlesWiltgen/Axiom](https://github.com/CharlesWiltgen/Axiom/) | ~188 (FM), suite ~67.1K total | Sessions, `@Generable`, tools, streaming, PCC, Dynamic Profiles, Evaluations | App Intents routed elsewhere; mega-suite cost; not monterey eval-gated | **MIT** |
| `foundation-models` (apple-intelligence) | [rshankras/claude-code-apple-skills](https://www.skills.sh/rshankras/claude-code-apple-skills/foundation-models) | Parent pack ~554 installs | Deep tutorial: availability → Generable → tools → streaming; iOS 27 companions | App Intents in sibling skills; long SKILL vs rules | **MIT** |
| `apple-foundation-models-skill` | [alessiorubicini/Apple-Foundation-Models-Agent-Skill](https://github.com/alessiorubicini/Apple-Foundation-Models-Agent-Skill) | Low (~16★) | Focused router + OS 26/27 refs | Thin on Evaluations/`fm`/App Intents as first-class | **MIT** |
| `local-ai-models` | [mintuz/skills](https://www.skills.sh/mintuz/skills/local-ai-models) | Niche | Strong practice gates (availability, single-flight, typed tools) | Mixes FM with MLX | **MIT** |
| `apple-foundation-models` | [jakerains/agentskills](https://www.skills.sh/jakerains/agentskills/apple-foundation-models) | ~12 | Caps + escalation; Image Playground | Image Playground OOS; weaker OS27 eval/CLI | **MIT** |
| `apple-foundation-models-production` | [coryparrry/apple-engineering-skills](https://www.skills.sh/coryparrry/apple-engineering-skills/apple-foundation-models-production) | ~2 | Production invariants | Thin on Dynamic Profiles / Evaluations / `fm` | **MIT** |
| `foundation-models-utilities` + language-model-protocol | [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities) | ~6 each | Official utilities: Chat Completions bridge, Skills/`SkillsBuilder`, DynamicProfile helpers | Utilities-only, not end-to-end app skill | **Apache-2.0** |
| `apple-intelligence-foundation-models` | [AutisticAF/…](https://github.com/AutisticAF/claude-code-apple-dev-plugin) | Not top | Overlaps rshankras | PolyForm Noncommercial — do not adapt | **PolyForm NC** |
| monterey `swift` | this repo | n/a | Swift 6 / SwiftUI production | **Zero** FM / Generable / LanguageModelSession | MIT |

**Differentiation:** rule-based incorrect/correct gates, primary-source citations, eval harness, App Intents + OS27 Profiles/Evaluations/`fm` in one focused skill, MIT commercial clarity, single install vs mega-suite. Summarize ideas from MIT peers in our own words; do not copy bodies.

---

## 3. Current facts (with sources)

Accessed 2026-11-29. Version floors: **iOS/macOS/… 26.0+** for core FM; **27.0+ / Xcode 27+** for Evaluations, many Dynamic Profile / AFM 3 surfaces, `fm` CLI on **macOS 27**.

### Platform and availability

- Module **FoundationModels**; on-device + Private Cloud Compute; guided generation; tools; Dynamic Profiles. Platforms: iOS 26.0+, iPadOS 26.0+, Mac Catalyst 26.0+, macOS 26.0+, visionOS 26.0+, watchOS 27.0+. ([Foundation Models](https://developer.apple.com/documentation/foundationmodels))
- AFM Core / Core Advanced → `SystemLanguageModel`; AFM Cloud → `PrivateCloudComputeLanguageModel`. Context sizes vary (~4–8K Core, 8K Core Advanced, 32K Cloud)—read `contextSize` / `variant` at runtime. Model timeline: AFM 2 (26.0+), AFM 2.1 (26.4+), AFM 3 / Core Advanced (27.0+). ([Detecting available Apple Foundation Models](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models))
- Gate on `SystemLanguageModel.default.availability` before model-dependent UI: `.available`, `.unavailable(.deviceNotEligible)`, `.unavailable(.modelNotReady)`, `.unavailable(.appleIntelligenceNotEnabled)` (OS 26; on OS 27 Apple Intelligence is on by default). ([Generating content…](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models))
- PCC requires `com.apple.developer.private-cloud-compute`; without entitlement first prompt can **fatal**. Availability ≠ permission. Check quota. ([Detecting available…](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models))

### Session and prompting

- Primary type: `LanguageModelSession`. Instructions steer role; prompts may be user text; prefer instructions over prompts. Reuse session for multiturn; new session for single-turn. One request at a time—check `isResponding`. ([LanguageModelSession](https://developer.apple.com/documentation/foundationmodels/languagemodelsession); [WWDC25/286](https://developer.apple.com/videos/play/wwdc2025/286/))
- On-device strengths: summarize, extract, classify/tag, refine, creative dialog. Avoid free-form: basic math, code generation, heavy multi-hop reasoning. Prefer `@Generable` / tools. ([Generating content…](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models))
- Prompting: short, imperative, single task; role in instructions; few-shot 2–15; for reasoning + Generable put `reasoningSteps` first. ([Prompting an on-device foundation model](https://developer.apple.com/documentation/foundationmodels/prompting-an-on-device-foundation-model))

### Guided generation

- `@Generable` / `@Guide`; constrained decoding; primitives include Bool/Int/Float/Double/Decimal/arrays; nested Generables; properties generate in declaration order; keep Guide text short. ([Generating Swift data structures…](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation))
- `session.respond(to:generating:)` → `response.content`. Schema often included in prompt (`includeSchemaInPrompt`); can disable when few-shot teaches shape. ([Generable](https://developer.apple.com/documentation/foundationmodels/generable); [code-along](https://developer.apple.com/events/resources/code-along-205/))

### Streaming

- Prefer snapshot streaming via `streamResponse` → `PartiallyGenerated` (optional properties), not raw token deltas. Bind SwiftUI with unwraps. Prefer non-streaming `respond` in background to reduce rate limits. ([streamResponse](https://developer.apple.com/documentation/foundationmodels/languagemodelsession/streamresponse(to:options:)); WWDC25/286)

### Tools

- `protocol Tool<Arguments, Output>: Sendable` with `name`, `description`, `@Generable` Arguments, `call(arguments:)`. Pass tools at session init. `GenerationOptions.toolCallingMode`: `.allowed` / `.required` / `.disallowed`. Catch `LanguageModelSession.ToolCallError`. ([Tool](https://developer.apple.com/documentation/foundationmodels/tool); [Expanding generation…](https://developer.apple.com/documentation/foundationmodels/expanding-generation-with-tool-calling))

### Product recipes

- Official code-along: availability → instructions → `@Generable` itinerary → few-shot → `streamResponse` + UI → tool → `prewarm()` + `includeSchemaInPrompt: false`. ([code-along-205](https://developer.apple.com/events/resources/code-along-205/))

### App Intents app skills (distinct from FM utilities skills)

- App Intents expose actions/entities to Apple Intelligence, Siri, Spotlight, Shortcuts. ([App Intents](https://developer.apple.com/documentation/appintents))
- App skills: `Skills.skillsbundle` → `Skills/<name>/SKILL.md` (YAML name+description + Markdown ≤10k). Guides multi-step orchestration; not deterministic; verify on device. ([Orchestrating complex actions with app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills))

### WWDC26+ (verified, not speculative)

| Item | Evidence |
|---|---|
| Dynamic Profiles | `DynamicInstructions`, `LanguageModelSession.Profile` / `DynamicProfile`, modifiers; one active profile. ([Composing dynamic sessions…](https://developer.apple.com/documentation/foundationmodels/composing-dynamic-sessions-with-instructions-and-profiles); [WWDC26/241](https://developer.apple.com/videos/play/wwdc2026/241/)) |
| Evaluations | Evaluating-prompts article; `ToolCallEvaluator` in Evaluations module, **iOS/macOS 27.0+, Xcode 27+**. ([Evaluating prompts…](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses); [WWDC26/299](https://developer.apple.com/videos/play/wwdc2026/299/)) |
| `fm` CLI | Preinstalled macOS 27: `fm`, `fm respond`, `fm chat`, schema helpers; `--model pcc`. ([WWDC26/334](https://developer.apple.com/videos/play/wwdc2026/334/); [marketing](https://developer.apple.com/foundation-models-framework/)) |
| Utilities package | Experimental abstractions: custom skills, context helpers, Chat Completions client. Look up current API in [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities)—do not invent initializers. |
| Multimodal / LanguageModel protocol | Image attachments, Vision tools, third-party providers via `LanguageModel`. (WWDC26/241; marketing) |

### Acceptable use

- Documented prohibited uses (CSAM, high-risk unsupervised medical/legal/finance decisions, biometric sensitive classification, circumventing guardrails, etc.). ([Acceptable use](https://developer.apple.com/support/terms/acceptable-use-requirements-for-the-foundation-models-framework/))

---

## 4. Common agent mistakes (skill requirements)

1. Skipping `SystemLanguageModel.default.availability` / fallbacks
2. Treating FM as a frontier LLM (math, code gen, huge prompts)
3. Parsing free-text JSON instead of `@Generable`
4. Concurrent `respond` / ignoring `isResponding`
5. Accumulating token deltas instead of `PartiallyGenerated` snapshots
6. Bloated `@Guide` / always including schema in prompt
7. Tools without Sendable / side-effect authority; PCC without entitlement
8. Confusing three “skills” concepts: coding Agent Skills vs App Intents `Skills.skillsbundle` vs FM utilities skills API
9. Assuming fixed 4096 context forever (ignore `contextSize`)
10. Shipping prompts/profiles without Evaluations (OS 27)

---

## 5. Gaps this skill fills

- Community skills strong on year-one basics; uneven on OS 27 Profiles / PCC / Evaluations / `fm` / App Intents app skills in one monterey-quality package
- Production peers state invariants but rarely incorrect/correct Swift tied to Apple snippets
- This repo’s `swift` has no FM coverage → **extend is wrong**
- Agents invent APIs—skill must force version floors and “look up current docs/package” for moving surfaces

---

## 6. Decision

**build** a new rule-based `foundation-models` skill.

Primary Apple docs and WWDC25/26 fully support locked 1C (WWDC26 items confirmed). No monterey skill covers the topic. Differentiate via rule-based gates, eval harness, App Intents + OS27 branches, focused single-skill install.

---

## 7. Baseline failures

Recorded from `evals/foundation-models/runs/2026-11-29-baseline/` (no skill). Baseline answers were often fluent on year-one APIs; gaps the skill must still enforce:

| Eval | What baseline got right | Concrete failures / missing knowledge |
|---|---|---|
| 1 availability-session-generable | Availability switch + `@Generable` + `respond(to:generating:)` | Light on `includeSchemaInPrompt` / `prewarm`; little guidance on context budget and property declaration order |
| 2 tool-calling-and-streaming | Tool + `streamResponse` + PartiallyGenerated snapshots | Tool type not consistently `Sendable`; no `isResponding` single-flight on the session; no toolCallingMode / ToolCallError |
| 3 wrong-premise-classic-foundation | Separates classic Foundation vs FoundationModels; rejects key-in-prompt | Still ships a full OpenAI `URLSession` recipe as a “recommendation” path when asked for Foundation Models—skill must refuse that as the FM solution and redirect harder |
| 4 edge-unavailable-and-single-flight | Availability table + Task cancel | Emphasizes Task cancel over session `isResponding`; weaker mapping of “never call respond until available” as a hard gate in one place |
| 5 dynamic-profiles-app-skills-eval | Profiles / app skills / fm / three-way skills table | Invents or over-specifies APIs (`LanguageModelSession(profile:)`, `@AppIntent(.tool)`, `ModelJudgeEvaluator`, utilities `Skills` types) without “look up current docs/package” / `#available` / OS 27 floors |

**Skill requirements derived from baseline:** encode incorrect/correct for availability+fallbacks, single-flight (`isResponding` + cancel), `@Generable` not JSON parse, snapshot streaming, Sendable tools + authority, wrong-premise classic Foundation/OpenAI, three “skills” disambiguation, Dynamic Profiles + App Intents bundle + Evaluations/`fm` with version floors and lookup discipline for moving APIs.

---

## 8. Feedback verification (2026-03-02)

External review type-checked Correct examples against the macOS 27 SDK. Claims verified against Apple primary docs (accessed 2026-03-02). Checked against macOS 27 / FoundationModels docs surface (SDK build not re-probed in CI on this date).

| Claim | Verdict | Primary evidence |
|---|---|---|
| `streamResponse` loop must assign `partial.content`, not `partial` | **CONFIRM** | [code-along-205](https://developer.apple.com/events/resources/code-along-205/): `self.itinerary = partialResponse.content`. Stream yields snapshots whose `.content` is `Content.PartiallyGenerated`. |
| `session-single-flight` Correct contradicts cancel prose | **CONFIRM** | Concurrent requests error; `isResponding` gates. Early `guard !isResponding` before `cancel()` prevents cancel-and-replace. Pick one policy. |
| PCC Correct must call availability + `quotaUsage.isLimitReached` | **CONFIRM** | [Detecting available…](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models): PCC availability cases + `if pccModel.quotaUsage.isLimitReached`; entitlement still required (first prompt can fatal). |
| Soften default `includeSchemaInPrompt: false` | **CONFIRM** | Code-along disables schema-in-prompt when few-shot already shows the shape—not for every “stable schema”. |
| Missing errors rule (`LanguageModelError` / deprecated `GenerationError`) | **CONFIRM gap** | [LanguageModelError](https://developer.apple.com/documentation/foundationmodels/languagemodelerror) (iOS/macOS 27+). Apple snippet falls back to `LanguageModelSession.GenerationError` on OS 26. |
| Missing context rule (`tokenCount`, condense, `transcriptErrorHandlingPolicy`) | **CONFIRM gap** | [Managing the context window](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window); [TN3193](https://developer.apple.com/documentation/Technotes/tn3193-managing-the-on-device-foundation-model-s-context-window). `tokenCount(for:)` on `SystemLanguageModel` is 26.4+. |
| Stuck `modelNotReady`: disk / power / Siri language | **PARTIAL** | Docs: `.modelNotReady` ≈ download/system work → retry. Storage/settings mainly under eligibility. Siri language affects Apple Intelligence availability/locale—not a distinct `modelNotReady` case. Do not invent power APIs. |
| Image `Attachment` + vision capability | **CONFIRM gap** | [WWDC26/241](https://developer.apple.com/videos/play/wwdc2026/241/); [framework marketing](https://developer.apple.com/foundation-models-framework/). OS 27+. |
| `GenerationOptions.samplingMode` rename | **CONFIRM gap** | OS 27: `samplingMode:` (26 uses `sampling:`). Also `temperature`, `maximumResponseTokens`. |
| Content tagging; custom adapters obsolete on OS 27 | **CONFIRM** | `SystemLanguageModel(useCase: .contentTagging)`. [Adapter toolkit](https://developer.apple.com/apple-intelligence/foundation-models-adapter/): 26.0.0 last release; not compatible with OS 27+. |
| Custom providers via `LanguageModel` protocol | **CONFIRM gap** | WWDC26/241 + marketing: local/server models conform to `LanguageModel`. |
| `sudo fm license` required first | **REJECT** | [WWDC26/334](https://developer.apple.com/videos/play/wwdc2026/334/): Terminal → `fm respond` / `fm chat`; no license step in primary docs. |
| Evaluations live in a test target + Swift sample | **PARTIAL / adopt** | Engineering guidance; cite [Evaluating prompts…](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses); look up current Evaluations symbols. |
| Undefined `session` / `database` in Correct blocks | **CONFIRM** | Make examples self-contained; add FoundationModels compile package. |

**Remediation decision:** fix compile/logic bugs first; add rules for errors, context, multimodal Attachment, GenerationOptions, content tagging/adapters, LanguageModel protocol; expand availability copy carefully; do **not** document `sudo fm license`.

---

## 9. Sources

### Official
- [Foundation Models](https://developer.apple.com/documentation/foundationmodels)
- [Foundation Models framework (marketing)](https://developer.apple.com/foundation-models-framework/)
- [Generating content…](https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models)
- [Prompting an on-device foundation model](https://developer.apple.com/documentation/foundationmodels/prompting-an-on-device-foundation-model)
- [Generating Swift data structures…](https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation)
- [Generable](https://developer.apple.com/documentation/foundationmodels/generable)
- [LanguageModelSession](https://developer.apple.com/documentation/foundationmodels/languagemodelsession)
- [LanguageModelError](https://developer.apple.com/documentation/foundationmodels/languagemodelerror)
- [Managing the context window](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window)
- [TN3193 Managing the on-device foundation model’s context window](https://developer.apple.com/documentation/Technotes/tn3193-managing-the-on-device-foundation-model-s-context-window)
- [tokenCount(for:)](https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/tokencount(for:))
- [Tool](https://developer.apple.com/documentation/foundationmodels/tool)
- [Expanding generation with tool calling](https://developer.apple.com/documentation/foundationmodels/expanding-generation-with-tool-calling)
- [Composing dynamic sessions…](https://developer.apple.com/documentation/foundationmodels/composing-dynamic-sessions-with-instructions-and-profiles)
- [Detecting available…](https://developer.apple.com/documentation/foundationmodels/detecting-available-apple-foundation-models)
- [Evaluating prompts…](https://developer.apple.com/documentation/foundationmodels/evaluating-prompts-to-measure-performance-and-improve-model-responses)
- [streamResponse](https://developer.apple.com/documentation/foundationmodels/languagemodelsession/streamresponse(to:options:))
- [ToolCallEvaluator](https://developer.apple.com/documentation/evaluations/toolcallevaluator)
- [Orchestrating complex actions with app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills)
- [App Intents](https://developer.apple.com/documentation/appintents)
- [Acceptable use](https://developer.apple.com/support/terms/acceptable-use-requirements-for-the-foundation-models-framework/)
- [Foundation Models adapter training](https://developer.apple.com/apple-intelligence/foundation-models-adapter/)
- [code-along-205](https://developer.apple.com/events/resources/code-along-205/)
- [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities)

### WWDC
- [WWDC25/286](https://developer.apple.com/videos/play/wwdc2025/286/)
- [WWDC26/241](https://developer.apple.com/videos/play/wwdc2026/241/)
- [WWDC26/299](https://developer.apple.com/videos/play/wwdc2026/299/)
- [WWDC26/334](https://developer.apple.com/videos/play/wwdc2026/334/)

### Prior art (secondary)
- skills.sh / GitHub listings in §2; do not treat as API truth
