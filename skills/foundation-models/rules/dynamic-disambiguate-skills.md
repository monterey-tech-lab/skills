---
title: Disambiguate Three Different Skills Concepts
impact: HIGH
impactDescription: prevents wiring Siri bundles Cursor skills or utilities APIs into the wrong layer
tags: dynamic, skills, App-Intents, utilities, Agent-Skills
---

## Disambiguate Three Different Skills Concepts

**Impact: HIGH (prevents wiring Siri bundles Cursor skills or utilities APIs into the wrong layer)**

“Skills” means three different things:

1. **Coding Agent Skills** — `SKILL.md` for Cursor/Claude/agents (this repository). Dev-time only.
2. **App Intents app skills** — `Skills.skillsbundle` / `Skills/<name>/SKILL.md` guiding Siri AI across tool intents.
3. **Foundation Models utilities skills API** — experimental in-session helpers in [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities) (read the package before using types).

Never install a Cursor skill into the app bundle as a Siri skill, and never assume utilities `Skills` types match App Intents front matter without checking the package.

**Incorrect (one “skills” folder for everything):**

```text
MyApp/Skills/plan-trip/SKILL.md
  → copied from a Cursor agent skill with scripts/ and MCP tips
  → expected to drive both Siri and LanguageModelSession automatically
```

**Correct (route by runtime):**

```text
Siri / Apple Intelligence multi-step
  → App Intents tool intents + Skills.skillsbundle (see intent-app-skills-bundle)

In-app mid-session behavior
  → Foundation Models Dynamic Profiles (+ optional utilities package after reading its API)

Coding agents helping you implement the app
  → Cursor / Claude Agent Skills (monterey foundation-models, swift, …)
```

Reference: [Orchestrating complex actions with app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills), [apple/foundation-models-utilities](https://github.com/apple/foundation-models-utilities), [WWDC26 session 241](https://developer.apple.com/videos/play/wwdc2026/241/)
