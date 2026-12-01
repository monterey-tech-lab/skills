# Foundation Models

Rule-based Agent Skill for Apple’s **FoundationModels** framework: on-device and Private Cloud Compute generation in Swift, plus App Intents app skills and OS 27 evaluation tooling.

## Install

```bash
npx skills add monterey-tech-lab/skills --skill foundation-models
```

## When to use

- `LanguageModelSession`, `SystemLanguageModel`, availability fallbacks
- `@Generable` / `@Guide`, Foundation Models `Tool`, `streamResponse`
- Dynamic Profiles, `Skills.skillsbundle`, Evaluations, `fm` CLI

## When not to use

- Classic Foundation (`FileManager`, `URLSession`) — not this framework
- OpenAI / Anthropic SDKs
- General Swift 6 / SwiftUI architecture → `swift`
- Coding-agent MCP / allow-list hygiene → `ai-security` / `mcp`

## Layout

- `SKILL.md` — entry, priorities, quick reference
- `rules/` — incorrect/correct rules by section
- `AGENTS.md` — generated full guide (`npm run build`)

## Version baseline

iOS/macOS **26.0+** for core APIs; **27.0+ / Xcode 27+** for Dynamic Profiles depth, Evaluations, and `fm` on macOS 27. Facts cited in `docs/research/foundation-models.md`.

## Attribution

Ideas summarized from Apple documentation and WWDC sessions. Community prior art (Axiom, rshankras, and others) informed gaps only; rule text and examples are original MIT-licensed content for this repository. Experimental utilities types must be verified against [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities) (Apache-2.0).
